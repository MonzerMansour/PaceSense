//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SpeziViews
import SwiftUI


/// Native SwiftUI weekly review (avoids ResearchKit presentation crashes).
struct WeeklyReviewForm: View {
    @Environment(\.dismiss) private var dismiss
    
    @State private var weekEnergy = "mixed"
    @State private var overdid = "once_or_twice"
    @State private var nextWeekGoal = "stay_course"
    @State private var viewState: ViewState = .idle
    
    private let onComplete: () async -> Void
    
    
    var body: some View {
        NavigationStack {
            formContent
                .navigationTitle("Weekly Pacing Review")
                .navigationBarTitleDisplayMode(.inline)
                .viewStateAlert(state: $viewState)
                .toolbar { formToolbar }
        }
    }
    
    
    private var formContent: some View {
        Form {
            Section("Energy this week") {
                Picker("Overall energy", selection: $weekEnergy) {
                    Text("Unstable / crashes").tag("unstable")
                    Text("Mixed").tag("mixed")
                    Text("Mostly steady").tag("steady")
                }
            }
            Section("Overdoing") {
                Picker("Did you overdo activity?", selection: $overdid) {
                    Text("Often").tag("often")
                    Text("Once or twice").tag("once_or_twice")
                    Text("Rarely / no").tag("rarely")
                }
            }
            Section("Next week focus") {
                Picker("Pacing focus", selection: $nextWeekGoal) {
                    Text("Protect more rest").tag("more_rest")
                    Text("Stay the course").tag("stay_course")
                    Text("Gentle consistent activity").tag("gentle_activity")
                }
            }
        }
    }
    
    
    @ToolbarContentBuilder private var formToolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Cancel") { dismiss() }
        }
        ToolbarItem(placement: .confirmationAction) {
            Button("Save") {
                Task {
                    viewState = .processing
                    await onComplete()
                    viewState = .idle
                    dismiss()
                }
            }
        }
    }
    
    
    init(onComplete: @escaping () async -> Void) {
        self.onComplete = onComplete
    }
}
