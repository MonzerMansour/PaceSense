//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Charts
import SwiftUI


struct WeekActivityChart: View {
    let points: [DayActivityPoint]
    
    
    var body: some View {
        Chart {
            ForEach(points) { point in
                BarMark(
                    x: .value("Day", point.date, unit: .day),
                    y: .value("Steps", point.steps ?? 0)
                )
                .foregroundStyle(point.status.color)
                .cornerRadius(4)
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day)) { _ in
                AxisGridLine()
                AxisValueLabel(format: .dateTime.weekday(.abbreviated))
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading)
        }
        .frame(height: 180)
        .accessibilityLabel("Past week steps versus goal and ceiling")
    }
}


struct PaceStatusLegend: View {
    var body: some View {
        HStack(spacing: 12) {
            legendSwatch(.inRange)
            legendSwatch(.belowGoal)
            legendSwatch(.overBudget)
            legendSwatch(.noData)
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
    }
    
    
    private func legendSwatch(_ status: DayPaceStatus) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(status.color)
                .frame(width: 8, height: 8)
            Text(status.legendTitle)
        }
    }
}
