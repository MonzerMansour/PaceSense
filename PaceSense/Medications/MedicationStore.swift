//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation
import Observation
import Spezi
import UserNotifications


/// Persists medicines, dose history, builds timeline slots, and schedules local reminders.
@Observable
final class MedicationStore: Module, DefaultInitializable, EnvironmentAccessible {
    private static let medsKey = "pacesense.medications"
    private static let logKey = "pacesense.medicationDoseLog"
    private static let notificationPrefix = "pacesense.med."
    
    
    @MainActor private(set) var medications: [Medication] = []
    @MainActor private(set) var doseLog: [TakenDoseRecord] = []
    
    
    init() {}
    
    
    func configure() {
        _Concurrency.Task { @MainActor in
            load()
            await rescheduleNotifications()
        }
    }
    
    
    @MainActor
    var todaySlots: [DoseSlot] {
        MedicationScheduleEngine.slotsToday(medications: medications)
    }
    
    
    @MainActor
    var upcomingSlots: [DoseSlot] {
        MedicationScheduleEngine.clusteredSlots(medications: medications, from: .now, horizonDays: 7)
            .filter { $0.scheduledAt >= .now }
    }
    
    
    @MainActor
    var nextSlot: DoseSlot? {
        MedicationScheduleEngine.nextSlot(medications: medications)
    }
    
    
    @MainActor
    func upsert(_ medication: Medication) {
        if let index = medications.firstIndex(where: { $0.id == medication.id }) {
            medications[index] = medication
        } else {
            medications.append(medication)
        }
        medications.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        save()
        _Concurrency.Task { await rescheduleNotifications() }
    }
    
    
    @MainActor
    func delete(_ medication: Medication) {
        medications.removeAll { $0.id == medication.id }
        doseLog.removeAll { $0.medicationID == medication.id }
        save()
        _Concurrency.Task { await rescheduleNotifications() }
    }
    
    
    /// Mark every medicine in a slot as taken now (or at the slot time if catching up).
    @MainActor
    func markTaken(_ slot: DoseSlot, at date: Date = .now) {
        for dose in slot.doses {
            doseLog.append(TakenDoseRecord(medicationID: dose.medicationID, takenAt: date))
            if let index = medications.firstIndex(where: { $0.id == dose.medicationID }) {
                medications[index].lastTaken = date
            }
        }
        // Keep log bounded.
        if doseLog.count > 400 {
            doseLog = Array(doseLog.suffix(400))
        }
        save()
        _Concurrency.Task { await rescheduleNotifications() }
    }
    
    
    @MainActor
    func wasTakenToday(medicationID: UUID, calendar: Calendar = .current) -> Bool {
        let start = calendar.startOfDay(for: .now)
        return doseLog.contains { $0.medicationID == medicationID && $0.takenAt >= start }
    }
    
    
    @MainActor
    func coachSummaryLine() -> String? {
        guard !medications.isEmpty else { return nil }
        let names = medications.map(\.name).joined(separator: ", ")
        if let next = nextSlot {
            let when = next.scheduledAt.formatted(date: .omitted, time: .shortened)
            return "Medicines (\(medications.count)): \(names). Next reminder: \(next.title) at \(when)."
        }
        return "Medicines (\(medications.count)): \(names)."
    }
    
    
    @MainActor
    private func load() {
        if let data = UserDefaults.standard.data(forKey: Self.medsKey),
           let decoded = try? JSONDecoder().decode([Medication].self, from: data) {
            medications = decoded
        } else {
            medications = []
        }
        if let data = UserDefaults.standard.data(forKey: Self.logKey),
           let decoded = try? JSONDecoder().decode([TakenDoseRecord].self, from: data) {
            doseLog = decoded
        } else {
            doseLog = []
        }
    }
    
    
    @MainActor
    private func save() {
        if let data = try? JSONEncoder().encode(medications) {
            UserDefaults.standard.set(data, forKey: Self.medsKey)
        }
        if let data = try? JSONEncoder().encode(doseLog) {
            UserDefaults.standard.set(data, forKey: Self.logKey)
        }
    }
    
    
    @MainActor
    func rescheduleNotifications() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        let pending = await center.pendingNotificationRequests()
        let stale = pending.map(\.identifier).filter { $0.hasPrefix(Self.notificationPrefix) }
        center.removePendingNotificationRequests(withIdentifiers: stale)
        
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else {
            return
        }
        
        let slots = upcomingSlots.prefix(16)
        for (index, slot) in slots.enumerated() {
            let content = UNMutableNotificationContent()
            content.title = "Medicine reminder"
            content.body = "\(slot.detail): \(slot.title)"
            content.sound = .default
            content.interruptionLevel = .timeSensitive
            
            let components = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: slot.scheduledAt
            )
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(
                identifier: "\(Self.notificationPrefix)\(index)-\(slot.id)",
                content: content,
                trigger: trigger
            )
            try? await center.add(request)
        }
    }
}
