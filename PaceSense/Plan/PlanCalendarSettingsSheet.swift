//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


struct PlanCalendarSettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(EventKitCalendarStore.self) private var calendarStore
    
    @State private var requesting = false
    
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Sync plan events to phone calendar", isOn: Binding(
                        get: { calendarStore.syncEnabled },
                        set: { calendarStore.syncEnabled = $0 }
                    ))
                } footer: {
                    Text("Exports to a separate “PaceSense” calendar. Your existing calendars are read so Coach and Plan can work around busy times.")
                }
                Section("Access") {
                    Label(
                        calendarStore.authorizationGranted ? "Calendar access granted" : "Calendar access needed",
                        systemImage: calendarStore.authorizationGranted ? "checkmark.circle.fill" : "exclamationmark.circle"
                    )
                    .foregroundStyle(calendarStore.authorizationGranted ? .green : .orange)
                    if !calendarStore.authorizationGranted {
                        Button(requesting ? "Requesting…" : "Grant calendar access") {
                            requesting = true
                            _Concurrency.Task {
                                _ = await calendarStore.requestAccess()
                                requesting = false
                            }
                        }
                        .disabled(requesting)
                    }
                }
            }
            .navigationTitle("Calendar sync")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
