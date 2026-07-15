//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


struct AlertsView: View {
    @Environment(AlertCenterStore.self) private var alertCenter
    @Environment(\.dismiss) private var dismiss
    
    
    var body: some View {
        NavigationStack {
            alertsContent
                .navigationTitle("Alerts")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Done") { dismiss() }
                    }
                    alertsToolbar
                }
        }
    }
    
    
    @ToolbarContentBuilder
    private var alertsToolbar: some ToolbarContent {
        if alertCenter.unreadCount > 0 {
            ToolbarItem(placement: .primaryAction) {
                Button("Mark all read") {
                    alertCenter.markAllRead()
                }
            }
        }
    }
    
    
    @ViewBuilder
    private var alertsContent: some View {
        if alertCenter.visibleAlerts.isEmpty {
            ContentUnavailableView(
                "No alerts yet",
                systemImage: "bell.slash",
                description: Text("Urgent vitals, medicine reminders, and pacing nudges will show up here and on your lock screen.")
            )
        } else {
            List {
                Section {
                    Text("Alerts sync from iPhone and Apple Watch health data in HealthKit. Paired watches receive the same notifications.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .listRowBackground(Color.clear)
                }
                ForEach(alertCenter.visibleAlerts) { alert in
                    AlertInboxRow(
                        alert: alert,
                        onSelect: { alertCenter.markRead(alert) },
                        onDismiss: { alertCenter.dismiss(alert) }
                    )
                }
            }
            .listStyle(.insetGrouped)
        }
    }
}


#Preview {
    AlertsView()
        .previewWith(standard: PaceSenseStandard()) {
            AlertCenterStore()
        }
}
