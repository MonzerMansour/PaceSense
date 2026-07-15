//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SpeziScheduler
import SwiftUI


/// Calendar-style day grid: duration events span hours; fixed-size items (meds / check-ins) are pin markers.
/// Overlapping items share the row side-by-side so none are fully covered.
struct PlanDayTimelineView: View {
    let day: Date
    let speziEvents: [Event]
    let doseSlots: [DoseSlot]
    let planOccurrences: [PlanOccurrence]
    let onOpenSpeziEvent: (Event) -> Void
    let onDeletePlanEvent: (UUID) -> Void
    let onMarkTaken: (DoseSlot) -> Void
    
    
    private let hourHeight: CGFloat = 72
    private let startHour = 6
    private let endHour = 22
    private let timeColumnWidth: CGFloat = 56
    private let fixedBlockHeight: CGFloat = 56
    private let columnSpacing: CGFloat = 4
    
    
    private var gridHeight: CGFloat {
        CGFloat(endHour - startHour + 1) * hourHeight
    }
    
    private var laidOutBlocks: [LaidOutBlock] {
        OverlapLayout.assignColumns(buildBlocks())
    }
    
    
    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            timeLabels
            GeometryReader { geometry in
                ZStack(alignment: .topLeading) {
                    hourLines
                    ForEach(laidOutBlocks) { item in
                        blockView(item, laneWidth: geometry.size.width)
                    }
                }
            }
            .frame(height: gridHeight)
        }
        .padding(.horizontal, 8)
    }
    
    
    private var timeLabels: some View {
        VStack(spacing: 0) {
            ForEach(startHour...endHour, id: \.self) { hour in
                Text(hourLabel(hour))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .frame(width: timeColumnWidth, height: hourHeight, alignment: .topTrailing)
                    .padding(.trailing, 6)
            }
        }
    }
    
    private var hourLines: some View {
        VStack(spacing: 0) {
            ForEach(startHour...endHour, id: \.self) { _ in
                VStack(spacing: 0) {
                    Rectangle()
                        .fill(.quaternary)
                        .frame(height: 1)
                    Spacer(minLength: 0)
                }
                .frame(height: hourHeight)
            }
        }
    }
    
    
    @ViewBuilder
    private func blockView(_ item: LaidOutBlock, laneWidth: CGFloat) -> some View {
        let top = yOffset(for: item.block.start)
        let height = blockHeight(for: item.block)
        let columnCount = CGFloat(max(item.columnCount, 1))
        let width = max((laneWidth - columnSpacing * (columnCount - 1)) / columnCount, 40)
        let leadingOffset = CGFloat(item.column) * (width + columnSpacing)
        
        Group {
            switch item.block.kind {
            case let .spezi(event):
                Button {
                    onOpenSpeziEvent(event)
                } label: {
                    card(item.block, showTaken: false)
                }
                .buttonStyle(.plain)
            case let .plan(occurrence):
                card(item.block, showTaken: false)
                    .contextMenu {
                        Button("Delete event", systemImage: "trash", role: .destructive) {
                            onDeletePlanEvent(occurrence.eventID)
                        }
                    }
            case let .medication(slot):
                card(item.block, showTaken: slot.scheduledAt <= .now.addingTimeInterval(2 * 3600)) {
                    onMarkTaken(slot)
                }
            }
        }
        .frame(width: width, height: height, alignment: .top)
        .offset(x: leadingOffset, y: top)
    }
    
    private func card(
        _ block: PlacedBlock,
        showTaken: Bool,
        onTaken: (() -> Void)? = nil
    ) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: block.systemImage)
                .font(.caption)
                .foregroundStyle(.tint)
                .frame(width: 14)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(block.title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                if !block.subtitle.isEmpty {
                    Text(block.subtitle)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 0)
            if showTaken, let onTaken {
                Button("Taken", action: onTaken)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.mini)
            }
        }
        .padding(6)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(Color.accentColor.opacity(0.25), lineWidth: 1)
        )
    }
    
    
    private func buildBlocks() -> [PlacedBlock] {
        var blocks: [PlacedBlock] = []
        
        for slot in doseSlots where Calendar.current.isDate(slot.scheduledAt, inSameDayAs: day) {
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
            let subtitle: String
            if occurrence.kind == .exercise {
                subtitle = "\(occurrence.durationMinutes) min · ~\(occurrence.estimatedEnergyCost) energy"
            } else {
                subtitle = "\(occurrence.durationMinutes) min"
            }
            blocks.append(
                PlacedBlock(
                    id: occurrence.id,
                    start: occurrence.start,
                    durationMinutes: occurrence.durationMinutes,
                    title: occurrence.title,
                    subtitle: subtitle,
                    systemImage: occurrence.kind.systemImage,
                    kind: .plan(occurrence)
                )
            )
        }
        
        return blocks
    }
    
    
    private func yOffset(for date: Date) -> CGFloat {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: date)
        let minute = calendar.component(.minute, from: date)
        let hoursFromStart = CGFloat(hour - startHour) + CGFloat(minute) / 60
        return max(0, hoursFromStart * hourHeight)
    }
    
    private func blockHeight(for block: PlacedBlock) -> CGFloat {
        if let minutes = block.durationMinutes {
            let raw = CGFloat(minutes) / 60 * hourHeight
            return min(max(raw, 36), gridHeight - yOffset(for: block.start))
        }
        return fixedBlockHeight
    }
    
    private func hourLabel(_ hour: Int) -> String {
        var components = DateComponents()
        components.hour = hour
        let date = Calendar.current.date(from: components) ?? .now
        return date.formatted(date: .omitted, time: .shortened)
    }
    
    private func icon(for event: Event) -> String {
        switch event.task.id {
        case "energy-check-in": "sun.max.fill"
        case "evening-check-in": "moon.stars.fill"
        case "weekly-pacing-review": "chart.bar.fill"
        default: "checklist"
        }
    }
}


private struct PlacedBlock: Identifiable {
    enum Kind {
        case medication(DoseSlot)
        case spezi(Event)
        case plan(PlanOccurrence)
    }
    
    let id: String
    let start: Date
    /// `nil` = fixed-size pin (meds / check-ins), not a duration span.
    let durationMinutes: Int?
    let title: String
    let subtitle: String
    let systemImage: String
    let kind: Kind
    
    
    /// End used for overlap packing (pins get a short virtual span).
    var packingEnd: Date {
        if let durationMinutes {
            return start.addingTimeInterval(TimeInterval(durationMinutes * 60))
        }
        return start.addingTimeInterval(40 * 60)
    }
}


private struct LaidOutBlock: Identifiable {
    var id: String { block.id }
    let block: PlacedBlock
    let column: Int
    let columnCount: Int
}


private enum OverlapLayout {
    /// Packs overlapping blocks into side-by-side columns (classic calendar layout).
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
