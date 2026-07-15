//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


struct MonthPaceCalendarView: View {
    let pointsByDayKey: [String: DayActivityPoint]
    
    @State private var visibleMonth: Date = .now
    
    
    private var calendar: Calendar { .current }
    
    private var monthTitle: String {
        visibleMonth.formatted(.dateTime.month(.wide).year())
    }
    
    private var daysInMonth: [Date?] {
        guard let interval = calendar.dateInterval(of: .month, for: visibleMonth),
              let dayCount = calendar.range(of: .day, in: .month, for: visibleMonth)?.count else {
            return []
        }
        let firstWeekday = calendar.component(.weekday, from: interval.start)
        let padCount = (firstWeekday - calendar.firstWeekday + 7) % 7
        let leadingPads = Array(repeating: Date?.none, count: padCount)
        let days: [Date?] = (0..<dayCount).compactMap { offset in
            calendar.date(byAdding: .day, value: offset, to: interval.start)
        }
        return leadingPads + days
    }
    
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                monthHeader
                weekdayHeader
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                    ForEach(Array(daysInMonth.enumerated()), id: \.offset) { _, date in
                        if let date {
                            NavigationLink {
                                DayPaceDetailView(date: date, pointsByDayKey: pointsByDayKey)
                            } label: {
                                dayCell(for: date)
                            }
                            .buttonStyle(.plain)
                        } else {
                            Color.clear.frame(height: 44)
                        }
                    }
                }
                PaceStatusLegend()
            }
            .padding()
        }
        .navigationTitle("Month at a glance")
        .navigationBarTitleDisplayMode(.inline)
    }
    
    
    private var monthHeader: some View {
        HStack {
            Button {
                visibleMonth = calendar.date(byAdding: .month, value: -1, to: visibleMonth) ?? visibleMonth
            } label: {
                Image(systemName: "chevron.left")
            }
            .accessibilityLabel("Previous month")
            
            Spacer()
            Text(monthTitle)
                .font(.headline)
            Spacer()
            
            Button {
                visibleMonth = calendar.date(byAdding: .month, value: 1, to: visibleMonth) ?? visibleMonth
            } label: {
                Image(systemName: "chevron.right")
            }
            .accessibilityLabel("Next month")
        }
    }
    
    
    private var weekdayHeader: some View {
        let symbols = calendar.veryShortWeekdaySymbols
        let start = calendar.firstWeekday - 1
        let ordered = Array(symbols[start...] + symbols[..<start])
        return HStack {
            ForEach(ordered, id: \.self) { symbol in
                Text(symbol)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
        }
    }
    
    
    private func dayCell(for date: Date) -> some View {
        let key = CheckInStore.dayKey(for: date)
        let point = pointsByDayKey[key]
        let status = point?.status ?? .noData
        let dayNumber = calendar.component(.day, from: date)
        
        return VStack(spacing: 2) {
            Text("\(dayNumber)")
                .font(.caption.weight(.semibold))
            if let steps = point?.steps, steps > 0 {
                Text("\(steps)")
                    .font(.system(size: 9, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            } else {
                Text("—")
                    .font(.system(size: 9))
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 44)
        .padding(.vertical, 4)
        .background(status.color.opacity(0.55), in: RoundedRectangle(cornerRadius: 8))
        .contentShape(RoundedRectangle(cornerRadius: 8))
        .accessibilityLabel("\(date.formatted(date: .abbreviated, time: .omitted)), \(status.legendTitle)")
        .accessibilityHint("Shows day details")
    }
}
