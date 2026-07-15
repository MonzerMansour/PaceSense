//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


struct CoachPlanCalendarWidget: View {
    @Environment(EventKitCalendarStore.self) private var calendarStore
    
    let proposal: CoachPlanProposal
    let onAdd: (Set<String>, Bool) -> Void
    let onDismiss: () -> Void
    
    @State private var selectedIDs: Set<String>
    @State private var syncToPhone = false
    @State private var requestingAccess = false
    
    
    init(
        proposal: CoachPlanProposal,
        onAdd: @escaping (Set<String>, Bool) -> Void,
        onDismiss: @escaping () -> Void
    ) {
        self.proposal = proposal
        self.onAdd = onAdd
        self.onDismiss = onDismiss
        _selectedIDs = State(initialValue: Set(proposal.planEvents.map(\.id)))
    }
    
    
    private var sortedEvents: [ProposedPlanEvent] {
        proposal.sortedEvents
    }
    
    private var allSelected: Bool {
        !sortedEvents.isEmpty && selectedIDs.count == sortedEvents.count
    }
    
    
    var body: some View {
        VStack(spacing: 0) {
            header
            Divider().opacity(0.35)
            eventList
            Divider().opacity(0.35)
            footer
        }
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.accentColor.opacity(0.18), lineWidth: 1)
        )
        .padding(.horizontal)
        .padding(.top, 4)
        .padding(.bottom, 6)
        .shadow(color: .black.opacity(0.08), radius: 8, y: -2)
    }
    
    
    private var header: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "calendar.badge.clock")
                .font(.title3)
                .foregroundStyle(Color.accentColor)
                .frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("Suggested plan")
                    .font(.subheadline.weight(.semibold))
                Text("Today · \(proposal.planEvents.count) blocks")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Button(action: onDismiss) {
                Image(systemName: "xmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dismiss plan")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }
    
    
    private var eventList: some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(Array(sortedEvents.enumerated()), id: \.element.id) { index, event in
                    eventRow(event)
                    if index < sortedEvents.count - 1 {
                        Divider()
                            .padding(.leading, 58)
                    }
                }
            }
        }
        .frame(maxHeight: 240)
    }
    
    
    private func eventRow(_ event: ProposedPlanEvent) -> some View {
        let isSelected = selectedIDs.contains(event.id)
        let accent = accentColor(for: event)
        
        return Button {
            toggle(event.id)
        } label: {
            HStack(alignment: .top, spacing: 10) {
                VStack(spacing: 2) {
                    Text(event.formattedStartTime())
                        .font(.caption.weight(.semibold).monospacedDigit())
                    Text(event.formattedEndTime())
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                .frame(width: 52, alignment: .trailing)
                
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(accent)
                    .frame(width: 4)
                    .padding(.vertical, 2)
                
                VStack(alignment: .leading, spacing: 3) {
                    Text(event.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                    HStack(spacing: 6) {
                        Label(event.kindLabel, systemImage: iconName(for: event))
                        Text("·")
                        Text("\(event.durationMinutes) min")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? Color.accentColor : Color.secondary.opacity(0.45))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(event.title), \(isSelected ? "selected" : "not selected")")
    }
    
    
    private var footer: some View {
        VStack(spacing: 10) {
            Toggle(isOn: $syncToPhone) {
                Label("Also add to phone calendar", systemImage: "iphone")
                    .font(.caption)
            }
            .toggleStyle(.switch)
            
            if syncToPhone && !calendarStore.authorizationGranted {
                calendarAccessPrompt
            }
            
            HStack(spacing: 10) {
                Button(allSelected ? "Deselect all" : "Select all") {
                    if allSelected {
                        selectedIDs.removeAll()
                    } else {
                        selectedIDs = Set(sortedEvents.map(\.id))
                    }
                }
                .buttonStyle(.bordered)
                .font(.subheadline.weight(.semibold))
                
                Spacer(minLength: 0)
                
                Button {
                    onAdd(selectedIDs, syncToPhone)
                } label: {
                    Text(selectedIDs.isEmpty ? "Add" : "Add (\(selectedIDs.count))")
                        .frame(minWidth: 88)
                }
                .buttonStyle(.borderedProminent)
                .font(.subheadline.weight(.semibold))
                .disabled(selectedIDs.isEmpty)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }
    
    
    private var calendarAccessPrompt: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.circle.fill")
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 6) {
                Text("Calendar access is required to add events to your phone.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Button(requestingAccess ? "Requesting…" : "Allow calendar access", action: requestCalendarAccess)
                    .buttonStyle(.bordered)
                    .font(.caption.weight(.semibold))
                    .disabled(requestingAccess)
            }
        }
    }
    
    
    private func requestCalendarAccess() {
        requestingAccess = true
        Task {
            _ = await calendarStore.requestAccess()
            requestingAccess = false
        }
    }
    
    
    private func toggle(_ id: String) {
        if selectedIDs.contains(id) {
            selectedIDs.remove(id)
        } else {
            selectedIDs.insert(id)
        }
    }
    
    
    private func accentColor(for event: ProposedPlanEvent) -> Color {
        switch event.kind.lowercased() {
        case "rest":
            return Color.purple
        case "movement", "exercise":
            return Color.teal
        case "appointment":
            return Color.blue
        default:
            return switch event.planKind {
            case .exercise: Color.teal
            case .appointment: Color.blue
            case .custom: Color.orange
            }
        }
    }
    
    
    private func iconName(for event: ProposedPlanEvent) -> String {
        switch event.kind.lowercased() {
        case "rest": "bed.double.fill"
        case "movement", "exercise": "figure.walk"
        case "appointment": "calendar"
        default: event.planKind.systemImage
        }
    }
}
