//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation
import SpeziScheduler
import SwiftUI


/// Lightweight calendar block for the Plan timeline (phone calendars + PaceSense export).
struct CalendarEventSummary: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let start: Date
    let durationMinutes: Int
    let calendarTitle: String
    let isFromPaceSenseCalendar: Bool
    
    
    var end: Date {
        start.addingTimeInterval(TimeInterval(durationMinutes * 60))
    }
}


struct PlacedBlock: Identifiable {
    enum Kind {
        case medication(DoseSlot)
        case spezi(Event)
        case plan(PlanOccurrence)
        case external(CalendarEventSummary)
    }
    
    let id: String
    let start: Date
    let durationMinutes: Int?
    let title: String
    let subtitle: String
    let systemImage: String
    let kind: Kind
    
    
    var packingEnd: Date {
        if let durationMinutes {
            return start.addingTimeInterval(TimeInterval(durationMinutes * 60))
        }
        return start.addingTimeInterval(40 * 60)
    }
}


struct LaidOutBlock: Identifiable {
    var id: String { block.id }
    let block: PlacedBlock
    let column: Int
    let columnCount: Int
}


enum OverlapLayout {
    static func assignColumns(_ blocks: [PlacedBlock]) -> [LaidOutBlock] {
        let sorted = blocks.sorted { lhs, rhs in
            if lhs.start != rhs.start {
                return lhs.start < rhs.start
            }
            return lhs.packingEnd > rhs.packingEnd
        }
        
        var result: [LaidOutBlock] = []
        var index = 0
        while index < sorted.count {
            var cluster = [sorted[index]]
            var clusterEnd = sorted[index].packingEnd
            var next = index + 1
            while next < sorted.count, sorted[next].start < clusterEnd {
                cluster.append(sorted[next])
                clusterEnd = max(clusterEnd, sorted[next].packingEnd)
                next += 1
            }
            
            var columnEnds: [Date] = []
            var columns = Array(repeating: 0, count: cluster.count)
            for (clusterIndex, block) in cluster.enumerated() {
                if let free = columnEnds.firstIndex(where: { $0 <= block.start }) {
                    columns[clusterIndex] = free
                    columnEnds[free] = block.packingEnd
                } else {
                    columns[clusterIndex] = columnEnds.count
                    columnEnds.append(block.packingEnd)
                }
            }
            
            let count = max(columnEnds.count, 1)
            for (clusterIndex, block) in cluster.enumerated() {
                result.append(
                    LaidOutBlock(block: block, column: columns[clusterIndex], columnCount: count)
                )
            }
            index = next
        }
        return result
    }
}


enum PlanTimelineBlockBuilder {
    static func blocks(
        day: Date,
        speziEvents: [Event],
        doseSlots: [DoseSlot],
        planOccurrences: [PlanOccurrence],
        phoneCalendarEvents: [CalendarEventSummary]
    ) -> [PlacedBlock] {
        var blocks: [PlacedBlock] = []
        let calendar = Calendar.current
        
        for slot in doseSlots where calendar.isDate(slot.scheduledAt, inSameDayAs: day) {
            blocks.append(
                PlacedBlock(
                    id: "med-\(slot.id)",
                    start: slot.scheduledAt,
                    durationMinutes: nil,
                    title: slot.title,
                    subtitle: slot.detail,
                    systemImage: "pills.fill",
                    kind: .medication(slot)
                )
            )
        }
        
        for event in speziEvents where !event.completed {
            blocks.append(
                PlacedBlock(
                    id: "spezi-\(event.id)",
                    start: event.occurrence.start,
                    durationMinutes: nil,
                    title: String(localized: event.task.title),
                    subtitle: "",
                    systemImage: icon(for: event),
                    kind: .spezi(event)
                )
            )
        }
        
        for occurrence in planOccurrences {
            blocks.append(planBlock(for: occurrence))
        }
        
        for external in phoneCalendarEvents where calendar.isDate(external.start, inSameDayAs: day) {
            blocks.append(
                PlacedBlock(
                    id: "phone-\(external.id)",
                    start: external.start,
                    durationMinutes: external.durationMinutes,
                    title: external.title,
                    subtitle: external.calendarTitle,
                    systemImage: "calendar",
                    kind: .external(external)
                )
            )
        }
        return blocks
    }
    
    
    private static func planBlock(for occurrence: PlanOccurrence) -> PlacedBlock {
        let subtitle: String
        if occurrence.kind == .exercise {
            subtitle = "\(occurrence.durationMinutes) min · ~\(occurrence.estimatedEnergyCost) energy"
        } else {
            subtitle = "\(occurrence.durationMinutes) min"
        }
        return PlacedBlock(
            id: occurrence.id,
            start: occurrence.start,
            durationMinutes: occurrence.durationMinutes,
            title: occurrence.title,
            subtitle: subtitle,
            systemImage: occurrence.kind.systemImage,
            kind: .plan(occurrence)
        )
    }
    
    
    private static func icon(for event: Event) -> String {
        switch event.task.id {
        case "energy-check-in": "sun.max.fill"
        case "evening-check-in": "moon.stars.fill"
        case "weekly-pacing-review": "chart.bar.fill"
        default: "checklist"
        }
    }
}


/// Draggable / tappable plan occurrence block on the day timeline.
struct PlanTimelineOccurrenceBlock: View {
    let occurrence: PlanOccurrence
    let title: String
    let subtitle: String
    let systemImage: String
    let width: CGFloat
    let height: CGFloat
    let top: CGFloat
    let leadingOffset: CGFloat
    let hourHeight: CGFloat
    let onEdit: () -> Void
    let onReschedule: (Date) -> Void
    let onDelete: () -> Void
    
    @State private var dragOffset: CGFloat = 0
    
    
    var body: some View {
        cardContent
            .frame(width: width, height: height, alignment: .top)
            .offset(x: leadingOffset, y: top + dragOffset)
            .gesture(dragGesture)
            .onTapGesture(perform: onEdit)
            .contextMenu {
                Button("Edit", systemImage: "pencil") { onEdit() }
                Button("Delete event", systemImage: "trash", role: .destructive, action: onDelete)
            }
            .accessibilityHint("Drag to reschedule or tap to edit")
    }
    
    
    private var cardContent: some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: systemImage)
                .font(.caption)
                .foregroundStyle(.tint)
                .frame(width: 14)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .lineLimit(2)
                if !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(6)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(Color.accentColor.opacity(0.25), lineWidth: 1)
        )
    }
    
    
    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                dragOffset = value.translation.height
            }
            .onEnded { value in
                let minutes = PlanTimelineSnap.dragMinutes(
                    translationY: value.translation.height,
                    hourHeight: hourHeight
                )
                if minutes != 0 {
                    let newStart = PlanTimelineSnap.snappedStart(
                        from: occurrence.start,
                        dragMinutes: minutes
                    )
                    onReschedule(newStart)
                }
                dragOffset = 0
            }
    }
}
