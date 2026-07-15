//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


/// Compact week agenda used when Plan’s Week mode is selected.
struct PlanWeekAgendaView: View {
    let weekDays: [Date]
    let focusedDayKey: String
    let occurrencesByDay: [String: [PlanOccurrence]]
    let doseCountsByDay: [String: Int]
    let onSelectDay: (Date) -> Void
    
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(weekDays, id: \.self) { day in
                let key = CheckInStore.dayKey(for: day)
                Button {
                    onSelectDay(day)
                } label: {
                    dayRow(
                        day: day,
                        selected: key == focusedDayKey,
                        occurrences: occurrencesByDay[key] ?? [],
                        doseCount: doseCountsByDay[key] ?? 0
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal)
    }
    
    
    private func dayRow(
        day: Date,
        selected: Bool,
        occurrences: [PlanOccurrence],
        doseCount: Int
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(day.formatted(.dateTime.weekday(.wide).month(.abbreviated).day()))
                    .font(.subheadline.weight(.semibold))
                Spacer()
                if doseCount > 0 {
                    Label("\(doseCount)", systemImage: "pills.fill")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            
            if occurrences.isEmpty && doseCount == 0 {
                Text("No planned events")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(occurrences.prefix(4)) { occurrence in
                    HStack(spacing: 6) {
                        Text(occurrence.start.formatted(date: .omitted, time: .shortened))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(width: 64, alignment: .leading)
                        Text(occurrence.title)
                            .font(.caption)
                        Text("\(occurrence.durationMinutes)m")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                if occurrences.count > 4 {
                    Text("+\(occurrences.count - 4) more")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            selected ? Color.accentColor.opacity(0.15) : Color(.secondarySystemBackground),
            in: RoundedRectangle(cornerRadius: 12)
        )
    }
}
