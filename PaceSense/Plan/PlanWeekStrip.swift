//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


struct PlanWeekStrip: View {
    let weekDays: [Date]
    let focusedDay: Date
    let onSelectDay: (Date) -> Void
    let onShiftWeek: (Int) -> Void
    
    
    var body: some View {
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
                        onShiftWeek(1)
                    } else if value.translation.width > 40 {
                        onShiftWeek(-1)
                    }
                }
        )
        .animation(.easeInOut(duration: 0.2), value: CheckInStore.dayKey(for: focusedDay))
    }
    
    
    private func dayChip(_ day: Date) -> some View {
        Button {
            onSelectDay(day)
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
}
