//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation


/// User-defined medicine entry for local pacing-style reminders (not clinical dosing advice).
struct Medication: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var name: String
    /// Hours between doses (e.g. 9, 12, 24).
    var intervalHours: Double
    /// Usual first / preferred time-of-day (hour & minute in local calendar).
    var preferredHour: Int
    var preferredMinute: Int
    /// Anchor used with interval — usually last dose taken.
    var lastTaken: Date?
    var notes: String
    var createdAt: Date
    
    
    init(
        id: UUID = UUID(),
        name: String,
        intervalHours: Double,
        preferredHour: Int,
        preferredMinute: Int,
        lastTaken: Date? = nil,
        notes: String = "",
        createdAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.intervalHours = intervalHours
        self.preferredHour = preferredHour
        self.preferredMinute = preferredMinute
        self.lastTaken = lastTaken
        self.notes = notes
        self.createdAt = createdAt
    }
    
    
    var intervalLabel: String {
        if intervalHours.truncatingRemainder(dividingBy: 24) == 0 {
            let days = Int(intervalHours / 24)
            return days == 1 ? "Once daily" : "Every \(days) days"
        }
        if intervalHours == floor(intervalHours) {
            return "Every \(Int(intervalHours)) hours"
        }
        return "Every \(intervalHours.formatted(.number.precision(.fractionLength(0...1)))) hours"
    }
    
    
    var preferredTimeLabel: String {
        var components = DateComponents()
        components.hour = preferredHour
        components.minute = preferredMinute
        let date = Calendar.current.date(from: components) ?? .now
        return date.formatted(date: .omitted, time: .shortened)
    }
}


/// A planned dose for one medicine (before clustering).
struct PlannedDose: Identifiable, Hashable, Sendable {
    var id: String { "\(medicationID.uuidString)-\(scheduledAt.timeIntervalSince1970)" }
    let medicationID: UUID
    let medicationName: String
    let scheduledAt: Date
}


/// One timeline / notification slot that may include several medicines taken together.
struct DoseSlot: Identifiable, Hashable, Sendable {
    var id: String {
        let meds = doses.map(\.medicationID.uuidString).sorted().joined(separator: "+")
        return "\(scheduledAt.timeIntervalSince1970)-\(meds)"
    }
    let scheduledAt: Date
    let doses: [PlannedDose]
    
    
    var title: String {
        let names = doses.map(\.medicationName)
        if names.count == 1 {
            return names[0]
        }
        return names.joined(separator: " + ")
    }
    
    
    var detail: String {
        if doses.count == 1 {
            return "Take now"
        }
        return "Take \(doses.count) together"
    }
}


struct TakenDoseRecord: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var medicationID: UUID
    var takenAt: Date
    
    
    init(id: UUID = UUID(), medicationID: UUID, takenAt: Date = .now) {
        self.id = id
        self.medicationID = medicationID
        self.takenAt = takenAt
    }
}
