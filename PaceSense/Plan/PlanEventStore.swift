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


/// Local persistence for user Plan calendar events.
@Observable
final class PlanEventStore: Module, DefaultInitializable, EnvironmentAccessible {
    private static let storageKey = "pacesense.planEvents"
    
    @MainActor private(set) var events: [PlanEvent] = []
    
    
    init() {}
    
    
    func configure() {
        _Concurrency.Task { @MainActor in
            load()
        }
    }
    
    
    @MainActor
    func upsert(_ event: PlanEvent) {
        if let index = events.firstIndex(where: { $0.id == event.id }) {
            events[index] = event
        } else {
            events.append(event)
        }
        save()
    }
    
    
    @MainActor
    func delete(_ eventID: UUID) {
        events.removeAll { $0.id == eventID }
        save()
    }
    
    
    @MainActor
    func event(for id: UUID) -> PlanEvent? {
        events.first { $0.id == id }
    }
    
    
    @MainActor
    func upsertBatch(_ newEvents: [PlanEvent]) {
        for event in newEvents {
            upsert(event)
        }
    }
    
    
    @MainActor
    func rescheduleOccurrence(_ occurrence: PlanOccurrence, to newStart: Date, calendar: Calendar = .current) {
        guard var event = event(for: occurrence.eventID) else { return }
        if event.recurrence == .none || event.recurrence == .weekly {
            event.start = newStart
        } else {
            let dayStart = calendar.startOfDay(for: event.start)
            let hour = calendar.component(.hour, from: newStart)
            let minute = calendar.component(.minute, from: newStart)
            event.start = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: dayStart) ?? newStart
        }
        upsert(event)
    }
    
    
    @MainActor
    func updateEventKitIdentifier(_ eventID: UUID, identifier: String?) {
        guard var event = event(for: eventID) else { return }
        event.eventKitIdentifier = identifier
        upsert(event)
    }
    
    
    @MainActor
    func occurrences(on day: Date, calendar: Calendar = .current) -> [PlanOccurrence] {
        let dayStart = calendar.startOfDay(for: day)
        guard let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart) else {
            return []
        }
        return events.flatMap { event in
            occurrenceDates(for: event, from: dayStart, until: dayEnd, calendar: calendar).map { start in
                let cost = ExerciseEnergyEstimator.estimatedCost(
                    type: event.exerciseType,
                    durationMinutes: event.durationMinutes
                )
                return PlanOccurrence(
                    id: "\(event.id.uuidString)-\(start.timeIntervalSince1970)",
                    eventID: event.id,
                    title: event.title,
                    kind: event.kind,
                    exerciseType: event.exerciseType,
                    start: start,
                    durationMinutes: event.durationMinutes,
                    estimatedEnergyCost: event.kind == .exercise ? cost : 0,
                    notes: event.notes
                )
            }
        }
        .sorted { $0.start < $1.start }
    }
    
    
    @MainActor
    func coachSummaryLine(for day: Date = .now) -> String? {
        let list = occurrences(on: day)
        guard !list.isEmpty else {
            return nil
        }
        let parts = list.map { item in
            let time = item.start.formatted(date: .omitted, time: .shortened)
            if item.kind == .exercise {
                return "\(time) \(item.title) (\(item.durationMinutes)m, ~\(item.estimatedEnergyCost) energy pts)"
            }
            return "\(time) \(item.title) (\(item.durationMinutes)m)"
        }
        return "Today's Plan events: " + parts.joined(separator: "; ")
    }
    
    
    @MainActor
    private func occurrenceDates(
        for event: PlanEvent,
        from rangeStart: Date,
        until rangeEnd: Date,
        calendar: Calendar
    ) -> [Date] {
        let eventDay = calendar.startOfDay(for: event.start)
        let hour = calendar.component(.hour, from: event.start)
        let minute = calendar.component(.minute, from: event.start)
        
        switch event.recurrence {
        case .none:
            guard eventDay >= rangeStart && eventDay < rangeEnd else {
                return []
            }
            return [event.start]
        case .daily, .weekdays, .weekly:
            var dates: [Date] = []
            var cursor = rangeStart
            while cursor < rangeEnd {
                let include: Bool
                switch event.recurrence {
                case .daily:
                    include = cursor >= eventDay
                case .weekdays:
                    let weekday = calendar.component(.weekday, from: cursor)
                    include = cursor >= eventDay && weekday != 1 && weekday != 7
                case .weekly:
                    include = cursor >= eventDay
                        && calendar.component(.weekday, from: cursor) == calendar.component(.weekday, from: event.start)
                case .none:
                    include = false
                }
                if include,
                   let stamped = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: cursor) {
                    dates.append(stamped)
                }
                guard let next = calendar.date(byAdding: .day, value: 1, to: cursor) else {
                    break
                }
                cursor = next
            }
            return dates
        }
    }
    
    
    @MainActor
    private func load() {
        guard let data = UserDefaults.standard.data(forKey: Self.storageKey),
              let decoded = try? JSONDecoder().decode([PlanEvent].self, from: data) else {
            events = []
            return
        }
        events = decoded
    }
    
    
    @MainActor
    private func save() {
        guard let data = try? JSONEncoder().encode(events) else {
            return
        }
        UserDefaults.standard.set(data, forKey: Self.storageKey)
    }
}
