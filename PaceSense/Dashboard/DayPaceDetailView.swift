//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


struct DayPaceDetailView: View {
    let pointsByDayKey: [String: DayActivityPoint]
    
    @Environment(CheckInStore.self) private var checkInStore
    
    @State private var selectedDate: Date
    
    
    private var calendar: Calendar { .current }
    
    private var dayTitle: String {
        selectedDate.formatted(.dateTime.weekday(.wide).month(.wide).day())
    }
    
    private var point: DayActivityPoint {
        let key = CheckInStore.dayKey(for: selectedDate)
        if let existing = pointsByDayKey[key] {
            return existing
        }
        return DashboardActivityBuilder.makePoint(
            dayKey: key,
            date: calendar.startOfDay(for: selectedDate),
            stepsByDay: [:],
            heartRateByDay: [:],
            checkIns: checkInStore.checkIns
        )
    }
    
    private var checkIn: EnergyCheckIn? {
        checkInStore.checkIns.first { $0.dayKey == point.dayKey }
    }
    
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                dayHeader
                statusCard
                metricsCard
                if let checkIn {
                    checkInCard(checkIn)
                }
            }
            .padding()
        }
        .navigationTitle("Day at a glance")
        .navigationBarTitleDisplayMode(.inline)
    }
    
    
    private var dayHeader: some View {
        HStack {
            Button {
                selectedDate = calendar.date(byAdding: .day, value: -1, to: selectedDate) ?? selectedDate
            } label: {
                Image(systemName: "chevron.left")
            }
            .accessibilityLabel("Previous day")
            
            Spacer()
            Text(dayTitle)
                .font(.headline)
                .multilineTextAlignment(.center)
            Spacer()
            
            Button {
                selectedDate = calendar.date(byAdding: .day, value: 1, to: selectedDate) ?? selectedDate
            } label: {
                Image(systemName: "chevron.right")
            }
            .accessibilityLabel("Next day")
        }
    }
    
    
    private var statusCard: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(point.status.color)
                .frame(width: 14, height: 14)
            Text(point.status.legendTitle)
                .font(.subheadline.weight(.semibold))
            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(point.status.color.opacity(0.55), in: RoundedRectangle(cornerRadius: 12))
    }
    
    
    private var metricsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            metricRow(
                title: "Steps",
                value: point.steps.map { "\($0)" } ?? "—",
                systemImage: "figure.walk"
            )
            metricRow(
                title: "Daily goal",
                value: "\(point.goal)",
                systemImage: "flag.checkered"
            )
            metricRow(
                title: "Pacing ceiling",
                value: "\(point.budget)",
                systemImage: "gauge.with.needle"
            )
            if let steps = point.steps, steps > 0 {
                let range = "\(point.goal)–\(point.budget)"
                metricRow(
                    title: "Vs range",
                    value: range,
                    systemImage: "chart.bar"
                )
            }
            metricRow(
                title: "Avg heart rate",
                value: heartRateLabel,
                systemImage: "heart.fill"
            )
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
    
    
    private var heartRateLabel: String {
        guard let averageHeartRate = point.averageHeartRate, averageHeartRate > 0 else {
            return "—"
        }
        return "\(Int(averageHeartRate.rounded())) bpm"
    }
    
    
    init(date: Date, pointsByDayKey: [String: DayActivityPoint]) {
        self.pointsByDayKey = pointsByDayKey
        self._selectedDate = State(initialValue: date)
    }
    
    
    private func checkInCard(_ checkIn: EnergyCheckIn) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Energy check-in", systemImage: "bolt.fill")
                .font(.subheadline.weight(.semibold))
            Text(checkIn.summaryLine)
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
    
    
    private func metricRow(title: String, value: String, systemImage: String) -> some View {
        HStack {
            Label(title, systemImage: systemImage)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.body.weight(.semibold))
                .monospacedDigit()
        }
        .font(.subheadline)
    }
}
