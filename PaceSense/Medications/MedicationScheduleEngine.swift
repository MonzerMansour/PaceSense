//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation


/// Builds and clusters medication dose times across several days.
enum MedicationScheduleEngine {
    /// Allowed window for dosing (local time). Night doses are nudged toward these bounds.
    static let dayStartHour = 7
    static let dayEndHour = 22
    /// Max shift when clustering meds into the same slot.
    static let clusterWindowMinutes = 45.0
    /// Max shift when nudging out of overnight hours.
    static let overnightSlackMinutes = 90.0
    
    
    /// Generate raw planned doses for a medicine over the next `horizonDays`.
    static func plannedDoses(
        for medication: Medication,
        from now: Date = .now,
        horizonDays: Int = 7,
        calendar: Calendar = .current
    ) -> [PlannedDose] {
        guard medication.intervalHours > 0 else { return [] }
        
        let horizon = calendar.date(byAdding: .day, value: horizonDays, to: now) ?? now
        let interval = medication.intervalHours * 3600
        
        var cursor: Date
        if let lastTaken = medication.lastTaken {
            cursor = lastTaken.addingTimeInterval(interval)
            // If somehow still in the past (interval very short), keep advancing.
            while cursor < now {
                cursor = cursor.addingTimeInterval(interval)
            }
        } else {
            cursor = nextPreferredOccurrence(of: medication, after: now, calendar: calendar)
        }
        
        var doses: [PlannedDose] = []
        while cursor <= horizon, doses.count < 48 {
            let nudged = nudgeIntoDayWindow(cursor, calendar: calendar)
            doses.append(
                PlannedDose(
                    medicationID: medication.id,
                    medicationName: medication.name,
                    scheduledAt: nudged
                )
            )
            cursor = nudged.addingTimeInterval(interval)
        }
        return doses
    }
    
    
    /// Cluster all medicines so nearby doses share a slot (easier multi-med take).
    static func clusteredSlots(
        medications: [Medication],
        from now: Date = .now,
        horizonDays: Int = 7,
        calendar: Calendar = .current
    ) -> [DoseSlot] {
        let raw = medications.flatMap {
            plannedDoses(for: $0, from: now, horizonDays: horizonDays, calendar: calendar)
        }
        .sorted { $0.scheduledAt < $1.scheduledAt }
        
        guard !raw.isEmpty else { return [] }
        
        let window = clusterWindowMinutes * 60
        var slots: [DoseSlot] = []
        var bucket: [PlannedDose] = [raw[0]]
        
        for dose in raw.dropFirst() {
            let anchor = bucket.map(\.scheduledAt).reduce(0) { $0 + $1.timeIntervalSinceReferenceDate } / Double(bucket.count)
            let anchorDate = Date(timeIntervalSinceReferenceDate: anchor)
            if abs(dose.scheduledAt.timeIntervalSince(anchorDate)) <= window,
               canCluster(dose, into: bucket, medications: medications) {
                bucket.append(dose)
            } else {
                slots.append(makeSlot(from: bucket, calendar: calendar))
                bucket = [dose]
            }
        }
        slots.append(makeSlot(from: bucket, calendar: calendar))
        return slots
    }
    
    
    static func slotsToday(
        medications: [Medication],
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [DoseSlot] {
        let start = calendar.startOfDay(for: now)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? now
        return clusteredSlots(medications: medications, from: start, horizonDays: 2, calendar: calendar)
            .filter { $0.scheduledAt >= start && $0.scheduledAt < end }
            .sorted { $0.scheduledAt < $1.scheduledAt }
    }
    
    
    static func nextSlot(
        medications: [Medication],
        after now: Date = .now
    ) -> DoseSlot? {
        clusteredSlots(medications: medications, from: now, horizonDays: 7)
            .first { $0.scheduledAt >= now }
    }
    
    
    // MARK: - Helpers
    
    private static func nextPreferredOccurrence(
        of medication: Medication,
        after now: Date,
        calendar: Calendar
    ) -> Date {
        var components = calendar.dateComponents([.year, .month, .day], from: now)
        components.hour = medication.preferredHour
        components.minute = medication.preferredMinute
        components.second = 0
        let todayPreferred = calendar.date(from: components) ?? now
        if todayPreferred > now {
            return todayPreferred
        }
        return calendar.date(byAdding: .day, value: 1, to: todayPreferred) ?? todayPreferred.addingTimeInterval(86400)
    }
    
    
    private static func nudgeIntoDayWindow(_ date: Date, calendar: Calendar) -> Date {
        let hour = calendar.component(.hour, from: date)
        let minute = calendar.component(.minute, from: date)
        if hour >= dayStartHour && hour < dayEndHour {
            return date
        }
        
        // Overnight → shift to morning (or previous evening if closer and within slack).
        var morning = calendar.dateComponents([.year, .month, .day], from: date)
        morning.hour = dayStartHour
        morning.minute = 0
        let morningDate = calendar.date(from: morning) ?? date
        
        var evening = calendar.dateComponents([.year, .month, .day], from: date)
        if hour < dayStartHour {
            // early morning → prefer that morning
            let delta = abs(morningDate.timeIntervalSince(date))
            if delta <= overnightSlackMinutes * 60 {
                return morningDate
            }
            return morningDate
        }
        
        // late night → prefer evening end of same day or next morning
        evening.hour = dayEndHour
        evening.minute = 0
        let eveningDate = calendar.date(from: evening) ?? date
        let nextMorning = calendar.date(byAdding: .day, value: 1, to: morningDate) ?? morningDate.addingTimeInterval(86400)
        
        let toEvening = abs(eveningDate.timeIntervalSince(date))
        let toMorning = abs(nextMorning.timeIntervalSince(date))
        if toEvening <= toMorning, toEvening <= overnightSlackMinutes * 60 {
            return eveningDate
        }
        if toMorning <= overnightSlackMinutes * 60 {
            return nextMorning
        }
        // Still shift into window even if beyond slack — avoid 3am alarms for pacing apps.
        _ = minute
        return hour < 12 ? morningDate : eveningDate
    }
    
    
    private static func canCluster(
        _ dose: PlannedDose,
        into bucket: [PlannedDose],
        medications: [Medication]
    ) -> Bool {
        // Don't put two doses of the *same* medicine in one slot.
        !bucket.contains { $0.medicationID == dose.medicationID }
    }
    
    
    private static func makeSlot(from doses: [PlannedDose], calendar: Calendar) -> DoseSlot {
        let average = doses.map(\.scheduledAt.timeIntervalSinceReferenceDate).reduce(0, +) / Double(doses.count)
        let at = nudgeIntoDayWindow(Date(timeIntervalSinceReferenceDate: average), calendar: calendar)
        let adjusted = doses.map {
            PlannedDose(medicationID: $0.medicationID, medicationName: $0.medicationName, scheduledAt: at)
        }
        return DoseSlot(scheduledAt: at, doses: adjusted)
    }
}
