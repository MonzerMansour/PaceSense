//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


struct WeeklyPacingCard: View {
    let aiWeekSummary: String
    let weeklyInsightText: String
    let weekPoints: [DayActivityPoint]
    let recentCheckIns: [EnergyCheckIn]
    
    @AppStorage(StorageKeys.homeTabSelection) private var selectedTab = HomeView.Tabs.today
    @AppStorage(StorageKeys.planDisplayMode) private var planDisplayMode = PlanDisplayMode.week.rawValue
    @AppStorage(StorageKeys.planFocusDayKey) private var planFocusDayKey = ""
    
    @State private var presentingWeeklyShare = false
    
    
    private var shareText: String {
        WeeklySummaryShareBuilder.message(
            aiWeekSummary: aiWeekSummary,
            weeklyInsightText: weeklyInsightText,
            recentCheckIns: recentCheckIns
        )
    }
    
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            Text(aiWeekSummary)
                .font(.subheadline)
            Text(weeklyInsightText)
                .font(.footnote)
                .foregroundStyle(.secondary)
            
            Button(action: openPlanWeek) {
                WeekActivityChart(points: weekPoints)
            }
            .buttonStyle(.plain)
            
            PaceStatusLegend()
            checkInList
            
            Button {
                presentingWeeklyShare = true
            } label: {
                Label("Share with care contacts", systemImage: "person.crop.circle.badge.plus")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            
            Text("Tap the chart to open that week in Plan.")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
        .sheet(isPresented: $presentingWeeklyShare) {
            WeeklySummaryShareView(summaryText: shareText)
        }
    }
    
    
    private var header: some View {
        HStack {
            Label("Weekly pacing", systemImage: "chart.bar.fill")
                .font(.headline)
            Spacer()
            NavigationLink(value: "monthCalendar") {
                Label("Month", systemImage: "calendar")
                    .font(.subheadline)
            }
        }
    }
    
    
    @ViewBuilder private var checkInList: some View {
        if !recentCheckIns.isEmpty {
            Text("Recent energy check-ins")
                .font(.subheadline.weight(.semibold))
            ForEach(recentCheckIns) { checkIn in
                HStack {
                    Text(checkIn.dayKey)
                    Spacer()
                    Text("\(checkIn.energyLevel)/10 · \(checkIn.sleepHours.formatted(.number.precision(.fractionLength(0...1))))h")
                        .foregroundStyle(.secondary)
                }
                .font(.footnote)
            }
        }
    }
    
    
    private func openPlanWeek() {
        planDisplayMode = PlanDisplayMode.week.rawValue
        planFocusDayKey = CheckInStore.dayKey(for: .now)
        selectedTab = .plan
    }
}
