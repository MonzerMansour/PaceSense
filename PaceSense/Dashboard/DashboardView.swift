//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import HealthKit
@_spi(TestingSupport) import SpeziAccount
import SpeziHealthKit
import SpeziHealthKitUI
import SpeziScheduler
import SpeziViews
import SwiftUI


struct DashboardView: View {
    @Environment(Account.self) private var account: Account?
    @Environment(AlertCenterStore.self) private var alertCenter
    @Environment(CheckInStore.self) private var checkInStore
    @Environment(MedicationStore.self) private var medicationStore
    @Environment(PaceSenseScheduler.self) private var scheduler: PaceSenseScheduler
    
    @HealthKitStatisticsQuery(.stepCount, aggregatedBy: [.sum], over: .day, timeRange: .today)
    private var todaysStepStats
    
    @HealthKitStatisticsQuery(.stepCount, aggregatedBy: [.sum], over: .day, timeRange: .last(days: 35))
    private var recentStepStats
    
    @HealthKitStatisticsQuery(.heartRate, aggregatedBy: [.average], over: .day, timeRange: .last(days: 35))
    private var recentHeartRateStats
    
    @HealthKitQuery(.heartRate, timeRange: .today, limit: 5)
    private var recentHeartRates
    
    @HealthKitCharacteristicQuery(.dateOfBirth)
    private var dateOfBirth
    
    @HealthKitQuery(.bodyMass, timeRange: .currentYear, limit: 1)
    private var bodyMassSamples
    
    @HealthKitQuery(.height, timeRange: .currentYear, limit: 1)
    private var heightSamples
    
    @HealthKitQuery(.bloodPressureSystolic, timeRange: .today, limit: 3)
    private var recentSystolicSamples
    
    @HealthKitQuery(.bloodPressureDiastolic, timeRange: .today, limit: 3)
    private var recentDiastolicSamples
    
    @HealthKitQuery(.bloodGlucose, timeRange: .today, limit: 3)
    private var recentGlucoseSamples
    
    @Binding private var presentingAccount: Bool
    
    @State private var presentingAlerts = false
    
    @AppStorage(StorageKeys.homeTabSelection) private var selectedTab = HomeView.Tabs.today
    @AppStorage(StorageKeys.coachPendingPrompt) private var coachPendingPrompt = ""
    
    
    private var stepsToday: Int {
        Int(todaysStepStats.first?.sumQuantity()?.doubleValue(for: .count()) ?? 0)
    }
    
    private var latestHeartRate: Int? {
        recentHeartRates.last.map {
            Int($0.quantity.doubleValue(for: SampleType<HKQuantitySample>.heartRate.displayUnit))
        }
    }
    
    private var stepBudget: Int {
        PacingBudget.suggestedSteps(checkIn: checkInStore.budgetSourceCheckIn)
    }
    
    private var stepGoal: Int {
        PacingBudget.suggestedStepGoal(checkIn: checkInStore.budgetSourceCheckIn)
    }
    
    private var todayPaceStatus: DayPaceStatus {
        DayPaceStatus.status(
            steps: stepsToday > 0 ? stepsToday : nil,
            goal: stepGoal,
            budget: stepBudget,
            averageHeartRate: latestHeartRate.map(Double.init)
        )
    }
    
    private var healthProfileLine: String? {
        HealthProfileFormatting.summaryLine(
            dateOfBirth: dateOfBirth,
            bodyMass: bodyMassSamples.last,
            height: heightSamples.last
        )
    }
    
    private var stepsByDayKey: [String: Int] {
        DashboardActivityBuilder.stepsByDay(from: recentStepStats)
    }
    
    private var heartRateByDayKey: [String: Double] {
        DashboardActivityBuilder.heartRateByDay(from: recentHeartRateStats)
    }
    
    private var weekPoints: [DayActivityPoint] {
        DashboardActivityBuilder.weekPoints(
            stepsByDay: stepsByDayKey,
            heartRateByDay: heartRateByDayKey,
            checkIns: checkInStore.checkIns
        )
    }
    
    private var pointsByDayKey: [String: DayActivityPoint] {
        DashboardActivityBuilder.allPoints(
            stepsByDay: stepsByDayKey,
            heartRateByDay: heartRateByDayKey,
            checkIns: checkInStore.checkIns
        )
    }
    
    private var weeklyInsightText: String {
        var steps: [String: Int] = [:]
        for point in weekPoints {
            if let value = point.steps {
                steps[point.dayKey] = value
            }
        }
        return PacingBudget.weeklyInsight(energyByDay: checkInStore.energyByDayLast7, stepsByDay: steps)
    }
    
    private var aiWeekSummary: String {
        WeeklyPaceSummary.localNarrative(
            points: weekPoints,
            energyByDay: checkInStore.energyByDayLast7,
            healthProfileLine: healthProfileLine
        )
    }
    
    
    private var vitalsSnapshot: DashboardHealthVitalsSnapshot {
        DashboardHealthVitalsSnapshot(
            stepsToday: stepsToday,
            stepGoal: stepGoal,
            latestHeartRate: latestHeartRate,
            latestSystolic: recentSystolicSamples.last,
            latestDiastolic: recentDiastolicSamples.last,
            latestGlucose: recentGlucoseSamples.last
        )
    }
    
    
    var body: some View {
        @Bindable var scheduler = scheduler
        
        NavigationStack {
            dashboardScrollContent
                .navigationTitle("Dashboard")
                .viewStateAlert(state: $scheduler.viewState)
                .navigationDestination(for: String.self, destination: destination)
                .toolbar { dashboardToolbar }
                .sheet(isPresented: $presentingAlerts) { AlertsView() }
                .task(id: vitalsSnapshot.evaluationToken) {
                    DashboardHealthAlertEvaluator.evaluate(
                        snapshot: vitalsSnapshot,
                        alertCenter: alertCenter,
                        medicationStore: medicationStore
                    )
                }
        }
    }
    
    
    private var dashboardScrollContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                DashboardEnergyBankCard(
                    stepsToday: stepsToday,
                    stepGoal: stepGoal,
                    stepBudget: stepBudget,
                    status: todayPaceStatus,
                    budgetSourceCheckIn: checkInStore.budgetSourceCheckIn,
                    latestHeartRate: latestHeartRate,
                    healthProfileLine: healthProfileLine
                )
                DashboardAIAssistCard(weeklyInsightText: weeklyInsightText, onOpenCoach: openCoach)
                WeeklyPacingCard(
                    aiWeekSummary: aiWeekSummary,
                    weeklyInsightText: weeklyInsightText,
                    weekPoints: weekPoints,
                    recentCheckIns: checkInStore.recent(days: 7)
                )
                disclaimer
            }
            .padding()
        }
    }
    
    
    private var disclaimer: some View {
        Text(
            "PaceSense helps you pace activity using steps and check-ins. "
            + "It does not diagnose, treat, or replace care from a clinician."
        )
        .font(.caption2)
        .foregroundStyle(.secondary)
    }
    
    
    @ToolbarContentBuilder private var dashboardToolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            NavigationLink(value: "contacts") {
                Label("Care contacts", systemImage: "cross.case")
            }
        }
        ToolbarItemGroup(placement: .topBarTrailing) {
            Button {
                presentingAlerts = true
            } label: {
                Label("Alerts", systemImage: alertsToolbarIcon)
            }
            .badge(alertCenter.unreadCount)
            if account != nil {
                AccountButton(isPresented: $presentingAccount)
            }
        }
    }
    
    
    private var alertsToolbarIcon: String {
        alertCenter.unreadCount > 0 ? "bell.badge.fill" : "bell"
    }
    
    
    init(presentingAccount: Binding<Bool>) {
        self._presentingAccount = presentingAccount
    }
    
    
    @ViewBuilder private func destination(_ route: String) -> some View {
        switch route {
        case "contacts":
            ContactsContent(presentingAccount: $presentingAccount)
        case "monthCalendar":
            MonthPaceCalendarView(pointsByDayKey: pointsByDayKey)
        default:
            EmptyView()
        }
    }
    
    
    private func openCoach(display: String, backend: String) {
        coachPendingPrompt = CoachPendingPromptCodec.encode(display: display, backend: backend)
        selectedTab = .coach
    }
}


#Preview {
    DashboardView(presentingAccount: .constant(false))
        .previewWith(standard: PaceSenseStandard()) {
            AlertCenterStore()
            CheckInStore()
            CareContactStore()
            MedicationStore()
            PaceSenseScheduler()
            HealthKit {
                CollectSamples(.stepCount)
                CollectSamples(.heartRate)
                CollectSamples(.bodyMass)
                CollectSamples(.height)
                CollectSamples(.bloodPressureSystolic)
                CollectSamples(.bloodPressureDiastolic)
                CollectSamples(.bloodGlucose)
                RequestReadAccess(characteristic: [HealthKitCharacteristic.dateOfBirth])
            }
            AccountConfiguration(service: InMemoryAccountService())
        }
}
