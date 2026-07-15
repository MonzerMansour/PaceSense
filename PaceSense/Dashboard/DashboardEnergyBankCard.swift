//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


struct DashboardEnergyBankCard: View {
    let stepsToday: Int
    let stepGoal: Int
    let stepBudget: Int
    let status: DayPaceStatus
    let budgetSourceCheckIn: EnergyCheckIn?
    let latestHeartRate: Int?
    let healthProfileLine: String?
    
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Energy Bank").font(.headline)
            Text("Self-management support — not medical advice.")
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(stepsToday)")
                    .font(.system(size: 40, weight: .semibold, design: .rounded))
                Text("steps")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
            Text("Goal \(stepGoal.formatted()) – ceiling \(stepBudget.formatted())")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            StepRangeProgressView(
                stepsToday: stepsToday,
                stepGoal: stepGoal,
                stepBudget: stepBudget,
                status: status
            )
            Label(status.legendTitle, systemImage: "circle.fill")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(status.color)
            budgetCaption
            if let latestHeartRate {
                Label("Latest heart rate \(latestHeartRate) bpm", systemImage: "heart.fill")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if let healthProfileLine {
                Label(healthProfileLine, systemImage: "figure.stand")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
    
    
    @ViewBuilder private var budgetCaption: some View {
        if let checkIn = budgetSourceCheckIn {
            Text(
                "Budget from "
                + (checkIn.dayKey == CheckInStore.dayKey(for: .now) ? "today’s" : "yesterday’s")
                + " check-in · \(checkIn.summaryLine)"
            )
            .font(.footnote)
            .foregroundStyle(.secondary)
            Label(
                "Sleep \(checkIn.sleepHours.formatted(.number.precision(.fractionLength(0...1)))) h",
                systemImage: "moon.zzz"
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
        } else {
            Text("Complete this morning’s check-in on Plan to personalize today’s budget.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }
}


struct StepRangeProgressView: View {
    let stepsToday: Int
    let stepGoal: Int
    let stepBudget: Int
    let status: DayPaceStatus
    
    
    var body: some View {
        let maxScale = Double(max(stepBudget, stepGoal, 1))
        let progress = min(Double(stepsToday) / maxScale, 1.0)
        let goalMarker = Double(stepGoal) / maxScale
        let ceilingMarker = Double(stepBudget) / maxScale
        
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.secondary.opacity(0.15))
                Capsule()
                    .fill(status.color)
                    .frame(width: proxy.size.width * progress)
                Rectangle()
                    .fill(Color.yellow.opacity(0.9))
                    .frame(width: 2, height: proxy.size.height)
                    .offset(x: proxy.size.width * goalMarker - 1)
                Rectangle()
                    .fill(Color.red.opacity(0.75))
                    .frame(width: 2, height: proxy.size.height)
                    .offset(x: proxy.size.width * ceilingMarker - 1)
            }
        }
        .frame(height: 10)
        .accessibilityLabel("Steps \(stepsToday) between goal \(stepGoal) and ceiling \(stepBudget)")
    }
}
