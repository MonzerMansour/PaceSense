//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


struct PlanAddEventSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(PlanEventStore.self) private var planStore
    @Environment(EventKitCalendarStore.self) private var calendarStore
    
    @AppStorage(StorageKeys.coachPendingPrompt) private var coachPendingPrompt = ""
    @AppStorage(StorageKeys.homeTabSelection) private var selectedTab = HomeView.Tabs.today
    
    @State private var kind: PlanEvent.Kind = .exercise
    @State private var exerciseType: PlanEvent.ExerciseType = .walk
    @State private var title = ""
    @State private var start = Date()
    @State private var end = Date().addingTimeInterval(60 * 60)
    @State private var durationMinutes = 30
    @State private var recurrence: PlanEvent.Recurrence = .none
    @State private var notes = ""
    @State private var syncToPhone = true
    
    private let day: Date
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
        case .appointment:
            let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? "Appointment" : trimmed
        case .custom:
            let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? "Plan event" : trimmed
        }
    }
    
    /// Duration used when saving (minutes stepper for exercise; start→end for appointment/custom).
    private var resolvedDurationMinutes: Int {
        switch kind {
        case .exercise:
            durationMinutes
        case .appointment, .custom:
            max(5, Int(end.timeIntervalSince(start) / 60))
        }
    }
    
    private var energyCost: Int {
        guard kind == .exercise else {
            return 0
        }
        return ExerciseEnergyEstimator.estimatedCost(type: exerciseType, durationMinutes: durationMinutes)
    }
    
    private var warning: String? {
        guard kind == .exercise else {
            return nil
        }
        return ExerciseEnergyEstimator.warningMessage(
            cost: energyCost,
            stepBudget: stepBudget,
            stepsToday: stepsToday
        )
    }
    
    
    var body: some View {
        NavigationStack {
            Form {
                basicsSection
                estimateSection
                notesSection
                if calendarStore.authorizationGranted {
                    Section {
                        Toggle("Also sync to PaceSense phone calendar", isOn: $syncToPhone)
                    }
                }
                coachSection
            }
            .navigationTitle("Add to Plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { sheetToolbar }
            .onAppear {
                start = Self.defaultStart(on: day)
                end = start.addingTimeInterval(60 * 60)
                syncToPhone = calendarStore.syncEnabled
            }
            .onChange(of: start) { _, newStart in
                if end <= newStart {
                    end = newStart.addingTimeInterval(60 * 30)
                }
            }
            .onChange(of: kind) { _, newKind in
                if newKind != .exercise, end <= start {
                    end = start.addingTimeInterval(60 * 60)
                }
            }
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
            } else {
                TextField("Title", text: $title)
            }
            
            DatePicker("Starts", selection: $start, displayedComponents: [.hourAndMinute])
            
            if kind == .exercise {
                Stepper("\(durationMinutes) minutes", value: $durationMinutes, in: 5...240, step: 5)
            } else {
                DatePicker("Ends", selection: $end, displayedComponents: [.hourAndMinute])
            }
            
            Picker("Repeat", selection: $recurrence) {
                ForEach(PlanEvent.Recurrence.allCases) { item in
                    Text(item.label).tag(item)
                }
            }
        }
    }
    
    @ViewBuilder private var estimateSection: some View {
        if kind == .exercise {
            Section {
                Text("Estimated energy load: ~\(energyCost) points")
                    .font(.subheadline)
                if let warning {
                    Text(warning)
                        .font(.footnote)
                        .foregroundStyle(.orange)
                } else {
                    Text("Looks compatible with today’s remaining budget.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text("Pacing estimate")
            } footer: {
                Text("Estimates are rough self-management guidance — not a clinical prescription.")
            }
        }
    }
    
    private var notesSection: some View {
        Section("Notes") {
            TextField("Optional details", text: $notes, axis: .vertical)
                .lineLimit(2...4)
        }
    }
    
    private var coachSection: some View {
        Section {
            Button("Ask Coach about this plan") {
                saveEvent()
                coachPendingPrompt = """
                    I planned \(resolvedTitle) for \(resolvedDurationMinutes) minutes \
                    (\(kind == .exercise ? exerciseType.label : kind.label)). \
                    Estimated energy ~\(energyCost). My step budget today is \(stepBudget) \
                    with \(stepsToday) steps so far. Is this too much, too little, or about right? \
                    Stay non-clinical and suggest a gentler alternative if needed.
                    """
                selectedTab = .coach
                dismiss()
            }
            .disabled(kind != .exercise && end <= start)
        }
    }
    
    @ToolbarContentBuilder private var sheetToolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Cancel") { dismiss() }
        }
        ToolbarItem(placement: .confirmationAction) {
            Button("Add") {
                saveEvent()
                dismiss()
            }
            .disabled(kind != .exercise && end <= start)
        }
    }
    
    
    init(day: Date, stepsToday: Int, stepBudget: Int) {
        self.day = day
        self.stepsToday = stepsToday
        self.stepBudget = stepBudget
    }
    
    
    private func saveEvent() {
        let calendar = Calendar.current
        let dayStart = calendar.startOfDay(for: day)
        let hour = calendar.component(.hour, from: start)
        let minute = calendar.component(.minute, from: start)
        let stamped = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: dayStart) ?? start
        
        let event = PlanEvent(
            title: resolvedTitle,
            kind: kind,
            exerciseType: kind == .exercise ? exerciseType : nil,
            start: stamped,
            durationMinutes: resolvedDurationMinutes,
            recurrence: recurrence,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        planStore.upsert(event)
        if syncToPhone && calendarStore.syncEnabled {
            _Concurrency.Task {
                if let identifier = try? await calendarStore.syncToPhoneCalendar(event) {
                    planStore.updateEventKitIdentifier(event.id, identifier: identifier)
                }
            }
        }
    }
    
    
    private static func defaultStart(on day: Date) -> Date {
        let calendar = Calendar.current
        let now = Date.now
        if calendar.isDate(day, inSameDayAs: now) {
            return now.addingTimeInterval(60 * 30)
        }
        return calendar.date(bySettingHour: 10, minute: 0, second: 0, of: day) ?? day
    }
}
