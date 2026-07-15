//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

@_spi(TestingSupport) import SpeziAccount
import SpeziHealthKit
import SpeziHealthKitUI
import SpeziScheduler
import SpeziViews
import SwiftUI


/// Plan tab: day timeline + medicines (merged former Meds tab).
struct PlanView: View {
    @Environment(Account.self) private var account: Account?
    @Environment(PaceSenseScheduler.self) private var scheduler: PaceSenseScheduler
    @Environment(CheckInStore.self) private var checkInStore
    @Environment(MedicationStore.self) private var medicationStore
    @Environment(PlanEventStore.self) private var planStore
    
    @Binding private var presentingAccount: Bool
    
    @AppStorage(StorageKeys.planDisplayMode) private var displayModeRaw = PlanDisplayMode.day.rawValue
    @AppStorage(StorageKeys.planFocusDayKey) private var focusDayKey = ""
    
    @HealthKitStatisticsQuery(.stepCount, aggregatedBy: [.sum], over: .day, timeRange: .today)
    private var todaysStepStats
    
    @State private var presentedEvent: Event?
    @State private var presentingAddEvent = false
    @State private var presentingAddMedicine = false
    @State private var editingMedication: Medication?
    
    
    private var displayMode: PlanDisplayMode {
        PlanDisplayMode(rawValue: displayModeRaw) ?? .day
    }
    
    private var displayModeBinding: Binding<PlanDisplayMode> {
        Binding(
            get: { displayMode },
            set: { displayModeRaw = $0.rawValue }
        )
    }
    
    private var focusedDay: Date {
        if focusDayKey.isEmpty {
            return Calendar.current.startOfDay(for: .now)
        }
        let formatter = DateFormatter()
        formatter.calendar = .current
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.date(from: focusDayKey) ?? Calendar.current.startOfDay(for: .now)
    }
    
    private var stepsToday: Int {
        Int(todaysStepStats.first?.sumQuantity()?.doubleValue(for: .count()) ?? 0)
    }
    
    private var stepBudget: Int {
        PacingBudget.suggestedSteps(checkIn: checkInStore.budgetSourceCheckIn)
    }
    
    
    var body: some View {
        @Bindable var scheduler = scheduler
        
        NavigationStack {
            planScrollContent
                .navigationTitle("Plan")
                .viewStateAlert(state: $scheduler.viewState)
                .toolbar { planToolbar }
                .fullScreenCover(item: $presentedEvent) { event in
                    EventView(event)
                }
                .sheet(isPresented: $presentingAddEvent) {
                    PlanAddEventSheet(day: focusedDay, stepsToday: stepsToday, stepBudget: stepBudget)
                }
                .sheet(isPresented: $presentingAddMedicine) {
                    NavigationStack {
                        MedicationEditorView()
                    }
                }
                .sheet(item: $editingMedication) { medication in
                    NavigationStack {
                        MedicationEditorView(existing: medication)
                    }
                }
                .onAppear {
                    if focusDayKey.isEmpty {
                        focusDayKey = CheckInStore.dayKey(for: .now)
                    }
                }
        }
    }
    
    
    private var planScrollContent: some View {
        ScrollView {
            VStack(spacing: 12) {
                modePicker
                weekStrip
                
                if displayMode == .week {
                    weekAgenda
                } else {
                    PlanDayContainer(
                        day: focusedDay,
                        doseSlots: doseSlots(for: focusedDay),
                        planOccurrences: planStore.occurrences(on: focusedDay),
                        onOpenSpeziEvent: { presentedEvent = $0 },
                        onDeletePlanEvent: { planStore.delete($0) },
                        onMarkTaken: { medicationStore.markTaken($0) }
                    )
                    .id(CheckInStore.dayKey(for: focusedDay))
                }
                
                PlanMedicinesSection(editingMedication: $editingMedication)
                disclaimer
            }
            .padding(.bottom, 24)
        }
    }
    
    private var weekAgenda: some View {
        PlanWeekAgendaView(
            weekDays: weekDays,
            focusedDayKey: CheckInStore.dayKey(for: focusedDay),
            occurrencesByDay: Dictionary(
                uniqueKeysWithValues: weekDays.map { day in
                    (CheckInStore.dayKey(for: day), planStore.occurrences(on: day))
                }
            ),
            doseCountsByDay: Dictionary(
                uniqueKeysWithValues: weekDays.map { day in
                    (CheckInStore.dayKey(for: day), doseSlots(for: day).count)
                }
            ),
            onSelectDay: { day in
                focusDayKey = CheckInStore.dayKey(for: day)
                displayModeRaw = PlanDisplayMode.day.rawValue
            }
        )
    }
    
    @ToolbarContentBuilder private var planToolbar: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Menu {
                Button("Add event", systemImage: "figure.run") {
                    presentingAddEvent = true
                }
                Button("Add medicine", systemImage: "pills") {
                    presentingAddMedicine = true
                }
            } label: {
                Image(systemName: "plus")
            }
            .accessibilityLabel("Add")
        }
        if account != nil {
            ToolbarItem(placement: .primaryAction) {
                AccountButton(isPresented: $presentingAccount)
            }
        }
    }
    
    private var modePicker: some View {
        Picker("Mode", selection: displayModeBinding) {
            ForEach(PlanDisplayMode.allCases) { mode in
                Text(mode.title).tag(mode)
            }
        }
        .pickerStyle(.segmented)
        .padding(.horizontal)
        .padding(.top, 8)
    }
    
    private var weekStrip: some View {
        HStack(spacing: 8) {
            ForEach(weekDays, id: \.self) { day in
                dayChip(day)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 6)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 24)
                .onEnded { value in
                    if value.translation.width < -40 {
                        shiftWeek(by: 1)
                    } else if value.translation.width > 40 {
                        shiftWeek(by: -1)
                    }
                }
        )
        .animation(.easeInOut(duration: 0.2), value: focusDayKey)
    }
    
    private func dayChip(_ day: Date) -> some View {
        Button {
            focusDayKey = CheckInStore.dayKey(for: day)
        } label: {
            VStack(spacing: 4) {
                Text(day.formatted(.dateTime.weekday(.narrow)))
                    .font(.caption2)
                Text(day.formatted(.dateTime.day()))
                    .font(.headline)
            }
            .frame(width: 44, height: 52)
            .background(
                CheckInStore.dayKey(for: day) == CheckInStore.dayKey(for: focusedDay)
                    ? Color.accentColor.opacity(0.2)
                    : Color.clear,
                in: RoundedRectangle(cornerRadius: 10)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(.quaternary)
            )
        }
        .buttonStyle(.plain)
    }
    
    private var disclaimer: some View {
        Text(
            "Reminders and plan events are for personal organization only. "
            + "PaceSense does not verify interactions, food rules, or clinical timing."
        )
        .font(.caption2)
        .foregroundStyle(.secondary)
        .padding(.horizontal)
        .padding(.top, 4)
    }
    
    private var weekDays: [Date] {
        let calendar = Calendar.current
        let anchor = focusedDay
        let weekday = calendar.component(.weekday, from: anchor)
        let startOffset = weekday - calendar.firstWeekday
        let normalized = startOffset >= 0 ? startOffset : startOffset + 7
        let weekStart = calendar.date(byAdding: .day, value: -normalized, to: calendar.startOfDay(for: anchor)) ?? anchor
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: weekStart) }
    }
    
    
    private func shiftWeek(by weeks: Int) {
        let calendar = Calendar.current
        guard let moved = calendar.date(byAdding: .weekOfYear, value: weeks, to: focusedDay) else {
            return
        }
        focusDayKey = CheckInStore.dayKey(for: moved)
    }
    
    
    init(presentingAccount: Binding<Bool>) {
        self._presentingAccount = presentingAccount
    }
    
    
    private func doseSlots(for day: Date) -> [DoseSlot] {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: day)
        return MedicationScheduleEngine.clusteredSlots(
            medications: medicationStore.medications,
            from: start,
            horizonDays: 2,
            calendar: calendar
        )
        .filter { calendar.isDate($0.scheduledAt, inSameDayAs: day) }
    }
}


/// Isolates `@EventQuery` so the day range can be recreated with `.id(dayKey)`.
private struct PlanDayContainer: View {
    let day: Date
    let doseSlots: [DoseSlot]
    let planOccurrences: [PlanOccurrence]
    let onOpenSpeziEvent: (Event) -> Void
    let onDeletePlanEvent: (UUID) -> Void
    let onMarkTaken: (DoseSlot) -> Void
    
    @EventQuery private var events: [Event]
    
    
    var body: some View {
        PlanDayTimelineView(
            day: day,
            speziEvents: events.filter { !$0.completed },
            doseSlots: doseSlots,
            planOccurrences: planOccurrences,
            onOpenSpeziEvent: onOpenSpeziEvent,
            onDeletePlanEvent: onDeletePlanEvent,
            onMarkTaken: onMarkTaken
        )
    }
    
    
    init(
        day: Date,
        doseSlots: [DoseSlot],
        planOccurrences: [PlanOccurrence],
        onOpenSpeziEvent: @escaping (Event) -> Void,
        onDeletePlanEvent: @escaping (UUID) -> Void,
        onMarkTaken: @escaping (DoseSlot) -> Void
    ) {
        self.day = day
        self.doseSlots = doseSlots
        self.planOccurrences = planOccurrences
        self.onOpenSpeziEvent = onOpenSpeziEvent
        self.onDeletePlanEvent = onDeletePlanEvent
        self.onMarkTaken = onMarkTaken
        let start = Calendar.current.startOfDay(for: day)
        let end = Calendar.current.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        self._events = EventQuery(in: start..<end)
    }
}
