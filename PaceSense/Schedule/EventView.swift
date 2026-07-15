//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SpeziScheduler
import SpeziViews
import SwiftUI


struct EventView: View {
    private let event: Event
    
    @Environment(CheckInStore.self) private var checkInStore
    @Environment(\.dismiss) private var dismiss
    
    @State private var viewState: ViewState = .idle
    
    
    private var taskID: String {
        event.task.id
    }
    
    private var isMorningCheckIn: Bool {
        taskID == "energy-check-in"
            || event.task.questionnaire?.id?.value?.string == "EnergyCheckIn"
    }
    
    
    var body: some View {
        Group {
            if isMorningCheckIn {
                EnergyCheckInForm { checkIn in
                    await finish {
                        checkInStore.upsert(checkIn)
                    }
                }
            } else if taskID == "evening-check-in" {
                EveningCheckInForm { evening in
                    await finish {
                        checkInStore.upsertEvening(evening)
                    }
                }
            } else if taskID == "weekly-pacing-review" {
                WeeklyReviewForm {
                    await finish {}
                }
            } else {
                EventGenericCompletionView(event: event) {
                    try event.complete()
                }
            }
        }
        .viewStateAlert(state: $viewState)
    }
    
    
    init(_ event: Event) {
        self.event = event
    }
    
    
    private func finish(update: @MainActor () -> Void) async {
        do {
            _ = try event.complete()
            await MainActor.run(body: update)
        } catch {
            await MainActor.run {
                viewState = .error(AnyLocalizedError(error: error))
            }
        }
    }
}


private struct EventGenericCompletionView: View {
    let event: Event
    let onComplete: () throws -> Void
    
    @Environment(\.dismiss) private var dismiss
    @State private var viewState: ViewState = .idle
    
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: "pause.circle")
                    .font(.largeTitle)
                    .foregroundStyle(.secondary)
                Text(String(localized: event.task.title))
                    .font(.title2.weight(.semibold))
                Text(String(localized: event.task.instructions))
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationTitle(String(localized: event.task.title))
            .navigationBarTitleDisplayMode(.inline)
            .viewStateAlert(state: $viewState)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", action: dismiss.callAsFunction)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Complete") {
                        do {
                            try onComplete()
                            dismiss()
                        } catch {
                            viewState = .error(AnyLocalizedError(error: error))
                        }
                    }
                }
            }
        }
    }
}
