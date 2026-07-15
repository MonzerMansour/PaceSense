//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


struct PlanEditEventSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(PlanEventStore.self) private var planStore
    @Environment(EventKitCalendarStore.self) private var calendarStore
    
    @State private var kind: PlanEvent.Kind
    @State private var exerciseType: PlanEvent.ExerciseType
    @State private var title: String
    @State private var start: Date
    @State private var end: Date
    @State private var durationMinutes: Int
    @State private var recurrence: PlanEvent.Recurrence
    @State private var notes: String
    @State private var syncToPhone = true
    
    private let eventID: UUID
    private let occurrenceDay: Date
    private let stepsToday: Int
    private let stepBudget: Int
    
    
    private var resolvedTitle: String {
        switch kind {
        case .exercise:
            if exerciseType == .other {
                let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
                return trimmed.isEmpty ? "Other" : trimmed
            }
            return exerciseType.label
        case .appointment, .custom:
            let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? kind.label : trimmed
        }
    }
    
    private var resolvedDurationMinutes: Int {
        kind == .exercise ? durationMinutes : max(5, Int(end.timeIntervalSince(start) / 60))
    }
    
    
    var body: some View {
        NavigationStack {
            Form {
                basicsSection
                if kind == .exercise {
                    estimateSection
                }
                Section("Notes") {
                    TextField("Optional details", text: $notes, axis: .vertical)
                        .lineLimit(2...4)
                }
                if calendarStore.authorizationGranted {
                    Section {
                        Toggle("Also sync to PaceSense phone calendar", isOn: $syncToPhone)
                    } footer: {
                        Text("Creates or updates events in a separate PaceSense calendar on your phone.")
                    }
                }
                Section {
                    Button("Delete event", role: .destructive, action: deleteEvent)
                }
            }
            .navigationTitle("Edit event")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveChanges() }
                        .disabled(kind != .exercise && end <= start)
                }
            }
            .onAppear { syncToPhone = calendarStore.syncEnabled }
        }
    }
    
    
    private var basicsSection: some View {
        Section {
            Picker("Type", selection: $kind) {
                ForEach(PlanEvent.Kind.allCases) { item in
                    Text(item.label).tag(item)
                }
            }
            .pickerStyle(.segmented)
            if kind == .exercise {
                Picker("Activity", selection: $exerciseType) {
                    ForEach(PlanEvent.ExerciseType.allCases) { item in
                        Text(item.label).tag(item)
                    }
                }
                if exerciseType == .other {
                    TextField("What activity?", text: $title)
                }
                Stepper("\(durationMinutes) minutes", value: $durationMinutes, in: 5...240, step: 5)
            } else {
                TextField("Title", text: $title)
                DatePicker("Ends", selection: $end, displayedComponents: [.hourAndMinute])
            }
            DatePicker("Starts", selection: $start, displayedComponents: [.hourAndMinute])
            Picker("Repeat", selection: $recurrence) {
                ForEach(PlanEvent.Recurrence.allCases) { item in
                    Text(item.label).tag(item)
                }
            }
        }
    }
    
    private var estimateSection: some View {
        let cost = ExerciseEnergyEstimator.estimatedCost(type: exerciseType, durationMinutes: durationMinutes)
        return Section("Pacing estimate") {
            Text("Estimated energy load: ~\(cost) points")
            if let warning = ExerciseEnergyEstimator.warningMessage(
                cost: cost, stepBudget: stepBudget, stepsToday: stepsToday
            ) {
                Text(warning).font(.footnote).foregroundStyle(.orange)
            }
        }
    }
    
    
    init(
        event: PlanEvent,
        occurrenceStart: Date,
        stepsToday: Int,
        stepBudget: Int
    ) {
        self.eventID = event.id
        self.occurrenceDay = occurrenceStart
        self.stepsToday = stepsToday
        self.stepBudget = stepBudget
        _kind = State(initialValue: event.kind)
        _exerciseType = State(initialValue: event.exerciseType ?? .walk)
        _title = State(initialValue: event.title)
        _start = State(initialValue: occurrenceStart)
        _end = State(initialValue: occurrenceStart.addingTimeInterval(TimeInterval(event.durationMinutes * 60)))
        _durationMinutes = State(initialValue: event.durationMinutes)
        _recurrence = State(initialValue: event.recurrence)
        _notes = State(initialValue: event.notes)
    }
    
    
    private func saveChanges() {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: start)
        let minute = calendar.component(.minute, from: start)
        let dayStart = calendar.startOfDay(for: occurrenceDay)
        let stamped = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: dayStart) ?? start
        
        var updated = planStore.event(for: eventID) ?? PlanEvent(
            id: eventID,
            title: resolvedTitle,
            kind: kind,
            start: stamped,
            durationMinutes: resolvedDurationMinutes
        )
        updated.title = resolvedTitle
        updated.kind = kind
        updated.exerciseType = kind == .exercise ? exerciseType : nil
        updated.start = stamped
        updated.durationMinutes = resolvedDurationMinutes
        updated.recurrence = recurrence
        updated.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        planStore.upsert(updated)
        
        if syncToPhone {
            _Concurrency.Task {
                if let identifier = try? await calendarStore.syncToPhoneCalendar(updated) {
                    planStore.updateEventKitIdentifier(eventID, identifier: identifier)
                }
            }
        }
        dismiss()
    }
    
    
    private func deleteEvent() {
        if let existing = planStore.event(for: eventID) {
            calendarStore.deleteFromPhoneCalendar(eventKitIdentifier: existing.eventKitIdentifier)
        }
        planStore.delete(eventID)
        dismiss()
    }
}
