//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation
import class ModelsR4.Questionnaire
import class ModelsR4.QuestionnaireResponse
import Spezi
import SpeziScheduler
import SpeziViews
import UserNotifications


@Observable
final class PaceSenseScheduler: Module, DefaultInitializable, EnvironmentAccessible {
    @Dependency(Scheduler.self) @ObservationIgnored private var scheduler
    
    @MainActor var viewState: ViewState = .idle
    
    
    init() {}
    
    
    /// Add or update the current list of task upon app startup.
    func configure() {
        do {
            try scheduler.createOrUpdateTask(
                id: "energy-check-in",
                title: "Morning Energy Check-In",
                instructions: "Log energy, sleep, PEM risk, and planned intensity to set today’s step budget.",
                category: .questionnaire,
                schedule: .daily(hour: 8, minute: 0, startingAt: .today)
            ) { context in
                context.questionnaire = Bundle.main.questionnaire(withName: "EnergyCheckInQuestionnaire")
            }
            
            try scheduler.createOrUpdateTask(
                id: "evening-check-in",
                title: "Evening Check-In",
                instructions: "Reflect on today’s pacing and set a gentle intent for tomorrow.",
                schedule: .daily(hour: 20, minute: 0, startingAt: .today)
            )
            
            try scheduler.createOrUpdateTask(
                id: "weekly-pacing-review",
                title: "Weekly Pacing Review",
                instructions: "Reflect on this week’s pacing and set a gentle focus for next week.",
                category: .questionnaire,
                schedule: .weekly(weekday: .sunday, hour: 18, minute: 0, startingAt: .today)
            ) { context in
                context.questionnaire = Bundle.main.questionnaire(withName: "WeeklyReviewQuestionnaire")
            }
            
            _Concurrency.Task {
                await Self.scheduleCheckInRemindersIfNeeded()
            }
        } catch {
            viewState = .error(AnyLocalizedError(error: error, defaultErrorDescription: "Failed to create or update scheduled tasks."))
        }
    }
    
    
    /// Local notifications if morning / evening check-ins may still be open.
    private static func scheduleCheckInRemindersIfNeeded() async {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else {
            return
        }
        
        center.removePendingNotificationRequests(withIdentifiers: [
            "pacesense.morning-checkin-reminder",
            "pacesense.evening-checkin-reminder",
            "pacesense.rest-window" // legacy scheduled rest
        ])
        
        await scheduleReminder(
            ReminderSpec(
                id: "pacesense.morning-checkin-reminder",
                title: "Morning check-in",
                body: "Take a minute to log energy and set today’s pacing budget.",
                hour: 10,
                minute: 0
            ),
            center: center
        )
        await scheduleReminder(
            ReminderSpec(
                id: "pacesense.evening-checkin-reminder",
                title: "Evening check-in",
                body: "Quick evening check-in helps shape tomorrow’s gentle plan.",
                hour: 20,
                minute: 15
            ),
            center: center
        )
    }
    
    
    private struct ReminderSpec {
        let id: String
        let title: String
        let body: String
        let hour: Int
        let minute: Int
    }
    
    
    private static func scheduleReminder(_ spec: ReminderSpec, center: UNUserNotificationCenter) async {
        let content = UNMutableNotificationContent()
        content.title = spec.title
        content.body = spec.body
        content.sound = .default
        
        var components = DateComponents()
        components.hour = spec.hour
        components.minute = spec.minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: spec.id, content: content, trigger: trigger)
        try? await center.add(request)
    }
}


extension Task.Context {
    @Property(coding: .json) var questionnaire: Questionnaire?
}
