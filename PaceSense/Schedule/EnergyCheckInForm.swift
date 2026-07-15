//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SpeziViews
import SwiftUI


/// Native SwiftUI morning check-in (avoids ResearchKit presentation crashes on iOS 26).
struct EnergyCheckInForm: View {
    @Environment(\.dismiss) private var dismiss
    
    @State private var energyLevel = 5
    @State private var sleepHours = 7.0
    @State private var pemCrash: EnergyCheckIn.PEMCrash = .no
    @State private var plannedIntensity: EnergyCheckIn.PlannedIntensity = .light
    @State private var viewState: ViewState = .idle
    
    private let onComplete: (EnergyCheckIn) async -> Void
    
    
    var body: some View {
        NavigationStack {
            formContent
                .navigationTitle("Morning Energy Check-In")
                .navigationBarTitleDisplayMode(.inline)
                .viewStateAlert(state: $viewState)
                .toolbar { formToolbar }
        }
    }
    
    
    private var formContent: some View {
        Form {
            energySection
            sleepSection
            pemSection
            planSection
            Section {
                Text("This is self-management support, not medical advice.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
    
    
    private var energySection: some View {
        Section {
            Text("How is your energy right now?")
                .font(.subheadline)
            Picker("Energy", selection: $energyLevel) {
                ForEach(0...10, id: \.self) { value in
                    Text(energyLabel(value)).tag(value)
                }
            }
            .pickerStyle(.wheel)
            .frame(maxHeight: 120)
            .accessibilityLabel("Energy level")
        } header: {
            Text("Energy (0–10)")
        }
    }
    
    
    private var sleepSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Hours slept")
                    Spacer()
                    Text(sleepHoursLabel)
                        .fontWeight(.semibold)
                        .monospacedDigit()
                }
                Slider(value: $sleepHours, in: 0...14, step: 0.5)
                    .accessibilityLabel("Hours slept")
                    .accessibilityValue(sleepHoursLabel)
                Text("Quality cue: \(EnergyCheckIn.quality(fromHours: sleepHours).rawValue.capitalized)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("Sleep last night")
        } footer: {
            Text("Drag to set hours (0–14). Short sleep lowers today’s suggested step budget.")
        }
    }
    
    
    private var pemSection: some View {
        Section("PEM / crash") {
            Picker("Did yesterday crash you?", selection: $pemCrash) {
                Text("Yes").tag(EnergyCheckIn.PEMCrash.yes)
                Text("Somewhat").tag(EnergyCheckIn.PEMCrash.somewhat)
                Text("No").tag(EnergyCheckIn.PEMCrash.no)
            }
            .pickerStyle(.segmented)
        }
    }
    
    
    private var planSection: some View {
        Section("Today’s plan") {
            Picker("Planned intensity", selection: $plannedIntensity) {
                Text("Rest").tag(EnergyCheckIn.PlannedIntensity.rest)
                Text("Light").tag(EnergyCheckIn.PlannedIntensity.light)
                Text("Normal").tag(EnergyCheckIn.PlannedIntensity.normal)
            }
            .pickerStyle(.segmented)
        }
    }
    
    
    private var sleepHoursLabel: String {
        let value = sleepHours.formatted(.number.precision(.fractionLength(0...1)))
        return "\(value) h"
    }
    
    
    @ToolbarContentBuilder private var formToolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Cancel") { dismiss() }
        }
        ToolbarItem(placement: .confirmationAction) {
            Button("Save") { Task { await save() } }
        }
    }
    
    
    init(onComplete: @escaping (EnergyCheckIn) async -> Void) {
        self.onComplete = onComplete
    }
    
    
    private func energyLabel(_ value: Int) -> String {
        switch value {
        case 0: return "0 — Drained"
        case 5: return "5 — Medium"
        case 10: return "10 — Fully charged"
        default: return "\(value)"
        }
    }
    
    
    @MainActor
    private func save() async {
        viewState = .processing
        let checkIn = EnergyCheckIn(
            dayKey: CheckInStore.dayKey(for: .now),
            date: .now,
            energyLevel: energyLevel,
            sleepHours: sleepHours,
            pemCrash: pemCrash,
            plannedIntensity: plannedIntensity
        )
        await onComplete(checkIn)
        viewState = .idle
        dismiss()
    }
}
