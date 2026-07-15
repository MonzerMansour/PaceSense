//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


struct AlertInboxRow: View {
    let alert: PaceSenseAlert
    let onSelect: () -> Void
    let onDismiss: () -> Void
    
    
    var body: some View {
        Button(action: onSelect) {
            rowContent
        }
        .buttonStyle(.plain)
        .swipeActions(edge: .trailing) {
            Button(role: .destructive, action: onDismiss) {
                Label("Dismiss", systemImage: "xmark")
            }
        }
    }
    
    
    private var rowContent: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: alert.systemImage)
                .font(.title3)
                .foregroundStyle(alert.isUrgent ? .red : .accentColor)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 4) {
                titleRow
                Text(alert.message)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
                Text(alert.createdAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 4)
    }
    
    
    private var titleRow: some View {
        HStack {
            Text(alert.title)
                .font(.subheadline.weight(.semibold))
            if alert.isUrgent {
                Text("Urgent")
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.red.opacity(0.15), in: Capsule())
                    .foregroundStyle(.red)
            }
            Spacer()
            if !alert.isRead {
                Circle()
                    .fill(Color.accentColor)
                    .frame(width: 8, height: 8)
            }
        }
    }
}
