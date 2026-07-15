//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import EventKit
import Foundation
import Observation
import Spezi
import UIKit


/// Reads the user's phone calendars for Coach context and exports PaceSense plan events to a dedicated calendar.
@Observable
final class EventKitCalendarStore: Module, DefaultInitializable, EnvironmentAccessible {
    private static let paceSenseCalendarTitle = "PaceSense"
    private static let planEventMarker = "pacesense-plan-event-id"
    
    
    @ObservationIgnored private let eventStore = EKEventStore()
    
    @MainActor private(set) var authorizationGranted = false
    @MainActor private(set) var paceSenseCalendarID: String?
    
    
    init() {}
    
    
    func configure() {
        _Concurrency.Task { @MainActor in
            refreshAuthorizationState()
            paceSenseCalendarID = UserDefaults.standard.string(forKey: StorageKeys.paceSenseCalendarIdentifier)
        }
    }
    
    
    @MainActor
    var syncEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: StorageKeys.calendarSyncEnabled) }
        set { UserDefaults.standard.set(newValue, forKey: StorageKeys.calendarSyncEnabled) }
    }
    
    
    @MainActor
    func refreshAuthorizationState() {
        let status = EKEventStore.authorizationStatus(for: .event)
        if #available(iOS 17.0, *) {
            authorizationGranted = status == .fullAccess || status == .writeOnly
        } else {
            authorizationGranted = status == .authorized
        }
    }
    
    
    @MainActor
    func requestAccess() async -> Bool {
        if #available(iOS 17.0, *) {
            do {
                if try await eventStore.requestFullAccessToEvents() {
                    refreshAuthorizationState()
                    return true
                }
                if try await eventStore.requestWriteOnlyAccessToEvents() {
                    refreshAuthorizationState()
                    return true
                }
                refreshAuthorizationState()
                return false
            } catch {
                refreshAuthorizationState()
                return false
            }
        } else {
            let granted = await withCheckedContinuation { continuation in
                eventStore.requestAccess(to: .event) { granted, _ in
                    continuation.resume(returning: granted)
                }
            }
            refreshAuthorizationState()
            return granted
        }
    }
    
    
    @MainActor
    func ensureAccessForExport() async -> Bool {
        refreshAuthorizationState()
        if authorizationGranted {
            return true
        }
        return await requestAccess()
    }
    
    
    @MainActor
    func events(on day: Date, calendar: Calendar = .current) -> [CalendarEventSummary] {
        guard authorizationGranted else { return [] }
        let start = calendar.startOfDay(for: day)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return [] }
        return events(in: start..<end)
    }
    
    
    @MainActor
    func events(in range: Range<Date>) -> [CalendarEventSummary] {
        guard authorizationGranted else { return [] }
        let predicate = eventStore.predicateForEvents(withStart: range.lowerBound, end: range.upperBound, calendars: nil)
        return eventStore.events(matching: predicate)
            .map { ekEvent in
                let minutes = max(5, Int(ekEvent.endDate.timeIntervalSince(ekEvent.startDate) / 60))
                let isPaceSense = ekEvent.calendar?.title == Self.paceSenseCalendarTitle
                return CalendarEventSummary(
                    id: ekEvent.eventIdentifier ?? UUID().uuidString,
                    title: ekEvent.title ?? "Busy",
                    start: ekEvent.startDate,
                    durationMinutes: minutes,
                    calendarTitle: ekEvent.calendar?.title ?? "Calendar",
                    isFromPaceSenseCalendar: isPaceSense
                )
            }
            .sorted { $0.start < $1.start }
    }
    
    
    @MainActor
    func coachDaySummary(for day: Date = .now) -> String? {
        let items = events(on: day).filter { !$0.isFromPaceSenseCalendar }
        guard !items.isEmpty else { return "Phone calendar today: no other events synced (or access not granted)." }
        let lines = items.prefix(12).map { item in
            let time = item.start.formatted(date: .omitted, time: .shortened)
            return "\(time) \(item.title) (\(item.calendarTitle))"
        }
        return "Phone calendar today: " + lines.joined(separator: "; ")
    }
    
    
    @MainActor
    func coachWeekSummary(anchorDay: Date = .now, calendar: Calendar = .current) -> String? {
        guard authorizationGranted,
              let interval = calendar.dateInterval(of: .weekOfYear, for: anchorDay) else {
            return nil
        }
        let busy = events(in: interval.start..<interval.end).filter { !$0.isFromPaceSenseCalendar }
        guard !busy.isEmpty else {
            return "Phone calendar this week: looks open — good room for gentle movement blocks."
        }
        let byDay = Dictionary(grouping: busy) { CheckInStore.dayKey(for: $0.start) }
        let summary = byDay.keys.sorted().prefix(7).map { key in
            let count = byDay[key]?.count ?? 0
            return "\(key): \(count) events"
        }
        return "Phone calendar this week: " + summary.joined(separator: ", ")
    }
    
    
    @MainActor
    @discardableResult
    func syncToPhoneCalendar(_ planEvent: PlanEvent, force: Bool = false) async throws -> String? {
        guard force || syncEnabled else { return nil }
        guard authorizationGranted else { return nil }
        let paceCalendar = try ensurePaceSenseCalendar()
        let ekEvent: EKEvent
        if let existingID = planEvent.eventKitIdentifier,
           let existing = eventStore.event(withIdentifier: existingID) {
            ekEvent = existing
        } else {
            ekEvent = EKEvent(eventStore: eventStore)
        }
        
        ekEvent.calendar = paceCalendar
        ekEvent.title = planEvent.title
        ekEvent.startDate = planEvent.start
        ekEvent.endDate = planEvent.end
        ekEvent.notes = planEvent.notes.isEmpty
            ? "\(Self.planEventMarker)=\(planEvent.id.uuidString)"
            : planEvent.notes + "\n\(Self.planEventMarker)=\(planEvent.id.uuidString)"
        ekEvent.alarms = [EKAlarm(relativeOffset: -10 * 60)]
        ekEvent.recurrenceRules = recurrenceRules(for: planEvent.recurrence)
        
        try eventStore.save(ekEvent, span: .futureEvents, commit: true)
        return ekEvent.eventIdentifier
    }
    
    
    @MainActor
    func deleteFromPhoneCalendar(eventKitIdentifier: String?) {
        guard syncEnabled,
              authorizationGranted,
              let eventKitIdentifier,
              let ekEvent = eventStore.event(withIdentifier: eventKitIdentifier) else {
            return
        }
        try? eventStore.remove(ekEvent, span: .futureEvents, commit: true)
    }
    
    
    @MainActor
    private func ensurePaceSenseCalendar() throws -> EKCalendar {
        if let paceSenseCalendarID,
           let calendar = eventStore.calendar(withIdentifier: paceSenseCalendarID) {
            return calendar
        }
        if let existing = eventStore.calendars(for: .event).first(where: { $0.title == Self.paceSenseCalendarTitle }) {
            paceSenseCalendarID = existing.calendarIdentifier
            UserDefaults.standard.set(existing.calendarIdentifier, forKey: StorageKeys.paceSenseCalendarIdentifier)
            return existing
        }
        guard let source = eventStore.defaultCalendarForNewEvents?.source
            ?? eventStore.sources.first(where: { $0.sourceType == .local })
            ?? eventStore.sources.first else {
            throw CalendarSyncError.noSource
        }
        let calendar = EKCalendar(for: .event, eventStore: eventStore)
        calendar.title = Self.paceSenseCalendarTitle
        calendar.cgColor = UIColor.systemTeal.cgColor
        calendar.source = source
        try eventStore.saveCalendar(calendar, commit: true)
        paceSenseCalendarID = calendar.calendarIdentifier
        UserDefaults.standard.set(calendar.calendarIdentifier, forKey: StorageKeys.paceSenseCalendarIdentifier)
        return calendar
    }
    
    
    private func recurrenceRules(for recurrence: PlanEvent.Recurrence) -> [EKRecurrenceRule]? {
        switch recurrence {
        case .none:
            return nil
        case .daily:
            return [EKRecurrenceRule(recurrenceWith: .daily, interval: 1, end: nil)]
        case .weekdays:
            let days = [EKWeekday.monday, .tuesday, .wednesday, .thursday, .friday]
                .map { EKRecurrenceDayOfWeek($0) }
            return [EKRecurrenceRule(
                recurrenceWith: .weekly,
                interval: 1,
                daysOfTheWeek: days,
                daysOfTheMonth: nil,
                monthsOfTheYear: nil,
                weeksOfTheYear: nil,
                daysOfTheYear: nil,
                setPositions: nil,
                end: nil
            )]
        case .weekly:
            return [EKRecurrenceRule(recurrenceWith: .weekly, interval: 1, end: nil)]
        }
    }
}


enum CalendarSyncError: Error {
    case noSource
}
