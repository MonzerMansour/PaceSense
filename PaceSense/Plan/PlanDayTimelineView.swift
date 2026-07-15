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
    let phoneCalendarEvents: [CalendarEventSummary]
    let onOpenSpeziEvent: (Event) -> Void
    let onEditPlanEvent: (PlanOccurrence) -> Void
    let onReschedulePlanEvent: (PlanOccurrence, Date) -> Void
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
        
        switch item.block.kind {
        case let .plan(occurrence):
            PlanTimelineOccurrenceBlock(
                occurrence: occurrence,
                title: item.block.title,
                subtitle: item.block.subtitle,
                systemImage: item.block.systemImage,
                width: width,
                height: height,
                top: top,
                leadingOffset: leadingOffset,
                hourHeight: hourHeight,
                onEdit: { onEditPlanEvent(occurrence) },
                onReschedule: { newStart in onReschedulePlanEvent(occurrence, newStart) },
                onDelete: { onDeletePlanEvent(occurrence.eventID) }
            )
        default:
            Group {
                switch item.block.kind {
                case let .spezi(event):
                    Button { onOpenSpeziEvent(event) } label: {
                        card(item.block, showTaken: false)
                    }
                    .buttonStyle(.plain)
                case .external:
                    card(item.block, showTaken: false)
                        .allowsHitTesting(false)
                case let .medication(slot):
                    card(item.block, showTaken: slot.scheduledAt <= .now.addingTimeInterval(2 * 3600)) {
                        onMarkTaken(slot)
                    }
                case .plan:
                    EmptyView()
                }
            }
            .frame(width: width, height: height, alignment: .top)
            .offset(x: leadingOffset, y: top)
        }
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
                .strokeBorder(borderColor(for: block), lineWidth: 1)
        )
    }
    
    
    private func borderColor(for block: PlacedBlock) -> Color {
        if case .external = block.kind {
            return Color.blue.opacity(0.35)
        }
        return Color.accentColor.opacity(0.25)
    }
    
    
    private func buildBlocks() -> [PlacedBlock] {
        PlanTimelineBlockBuilder.blocks(
            day: day,
            speziEvents: speziEvents,
            doseSlots: doseSlots,
            planOccurrences: planOccurrences,
            phoneCalendarEvents: phoneCalendarEvents
        )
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
}
