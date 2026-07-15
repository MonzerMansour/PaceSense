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


/// In-app alert inbox plus local notifications (phone and paired Apple Watch).
@Observable
final class AlertCenterStore: Module, DefaultInitializable, EnvironmentAccessible {
    private static let storageKey = "pacesense.alerts"
    private static let notificationPrefix = "pacesense.alert."
    private static let dedupeWindow: TimeInterval = 2 * 60 * 60
    
    
    @MainActor private(set) var alerts: [PaceSenseAlert] = []
    
    
    init() {}
    
    
    func configure() {
        _Concurrency.Task { @MainActor in
            load()
            await registerNotificationCategories()
        }
    }
    
    
    @MainActor
    var unreadCount: Int {
        alerts.filter { !$0.isRead && !$0.isDismissed }.count
    }
    
    
    @MainActor
    var pendingUrgentAlert: PaceSenseAlert? {
        alerts.first { $0.isUrgent && !$0.isDismissed && !$0.isRead }
    }
    
    
    @MainActor
    var visibleAlerts: [PaceSenseAlert] {
        alerts.filter { !$0.isDismissed }
    }
    
    
    @MainActor
    func ingestVitals(
        heartRate: Double?,
        systolic: Double?,
        diastolic: Double?,
        glucoseMGDL: Double?
    ) {
        var candidates: [PaceSenseAlert] = []
        if let heartRate, heartRate > 0, let alert = HealthVitalsEvaluator.evaluateHeartRate(heartRate) {
            candidates.append(alert)
        }
        if let systolic, let diastolic, systolic > 0, diastolic > 0,
           let alert = HealthVitalsEvaluator.evaluateBloodPressure(systolic: systolic, diastolic: diastolic) {
            candidates.append(alert)
        }
        if let glucoseMGDL, glucoseMGDL > 0, let alert = HealthVitalsEvaluator.evaluateGlucoseMGDL(glucoseMGDL) {
            candidates.append(alert)
        }
        for candidate in candidates {
            recordIfNew(candidate)
        }
    }
    
    
    @MainActor
    func ingestMovementNudge(steps: Int, goal: Int) {
        recordIfNew(HealthVitalsEvaluator.movementBelowGoal(steps: steps, goal: goal))
    }
    
    
    @MainActor
    func syncMedicationSlots(_ slots: [DoseSlot]) {
        let windowStart = Date.now.addingTimeInterval(-30 * 60)
        let windowEnd = Date.now.addingTimeInterval(15 * 60)
        for slot in slots where slot.scheduledAt >= windowStart && slot.scheduledAt <= windowEnd {
            recordIfNew(HealthVitalsEvaluator.medicationDue(slot: slot))
        }
    }
    
    
    @MainActor
    func markRead(_ alert: PaceSenseAlert) {
        guard let index = alerts.firstIndex(where: { $0.id == alert.id }) else { return }
        alerts[index].isRead = true
        save()
    }
    
    
    @MainActor
    func markAllRead() {
        for index in alerts.indices {
            alerts[index].isRead = true
        }
        save()
    }
    
    
    @MainActor
    func dismiss(_ alert: PaceSenseAlert) {
        guard let index = alerts.firstIndex(where: { $0.id == alert.id }) else { return }
        alerts[index].isDismissed = true
        alerts[index].isRead = true
        save()
    }
    
    
    @MainActor
    func dismissPendingUrgent() {
        guard let urgent = pendingUrgentAlert,
              let index = alerts.firstIndex(where: { $0.id == urgent.id }) else {
            return
        }
        alerts[index].isDismissed = true
        alerts[index].isRead = true
        save()
    }
    
    
    @MainActor
    private func recordIfNew(_ alert: PaceSenseAlert) {
        let duplicate = alerts.contains { existing in
            existing.kind == alert.kind
                && !existing.isDismissed
                && alert.createdAt.timeIntervalSince(existing.createdAt) < Self.dedupeWindow
        }
        guard !duplicate else { return }
        
        alerts.insert(alert, at: 0)
        if alerts.count > 120 {
            alerts = Array(alerts.prefix(120))
        }
        save()
        
        if alert.isUrgent {
            _Concurrency.Task { await schedulePushNotification(for: alert) }
        }
    }
    
    
    @MainActor
    private func load() {
        guard let data = UserDefaults.standard.data(forKey: Self.storageKey),
              let decoded = try? JSONDecoder().decode([PaceSenseAlert].self, from: data) else {
            alerts = []
            return
        }
        alerts = decoded
    }
    
    
    @MainActor
    private func save() {
        if let data = try? JSONEncoder().encode(alerts) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
    }
    
    
    @MainActor
    private func registerNotificationCategories() async {
        let center = UNUserNotificationCenter.current()
        let open = UNNotificationAction(identifier: "OPEN_ALERT", title: "Open PaceSense", options: [.foreground])
        let urgent = UNNotificationCategory(
            identifier: "PACE_URGENT",
            actions: [open],
            intentIdentifiers: [],
            options: [.customDismissAction]
        )
        let routine = UNNotificationCategory(
            identifier: "PACE_ROUTINE",
            actions: [open],
            intentIdentifiers: [],
            options: []
        )
        center.setNotificationCategories([urgent, routine])
    }
    
    
    @MainActor
    private func schedulePushNotification(for alert: PaceSenseAlert) async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else {
            return
        }
        
        let content = UNMutableNotificationContent()
        content.title = alert.title
        content.body = alert.message
        content.sound = .default
        content.categoryIdentifier = alert.isUrgent ? "PACE_URGENT" : "PACE_ROUTINE"
        if alert.isUrgent {
            content.interruptionLevel = .timeSensitive
        }
        content.userInfo = ["alertID": alert.id.uuidString]
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        let request = UNNotificationRequest(
            identifier: "\(Self.notificationPrefix)\(alert.id.uuidString)",
            content: content,
            trigger: trigger
        )
        try? await center.add(request)
    }
}
