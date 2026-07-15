//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SpeziViews
import SwiftUI


/// End-of-day check-in used to inform tomorrow’s pacing and Coach context.
struct EveningCheckInForm: View {
    @Environment(\.dismiss) private var dismiss
    
    @State private var energyLevel = 5
    @State private var overdid = false
    @State private var crashFeeling: EnergyCheckIn.PEMCrash = .no
    @State private var tomorrowIntent: EnergyCheckIn.PlannedIntensity = .light
    @State private var note = ""
    @State private var viewState: ViewState = .idle
    
    private let onComplete: (EveningCheckIn) async -> Void
    
    
    var body: some View {
        NavigationStack {
            formContent
                .navigationTitle("Evening Check-In")
                .navigationBarTitleDisplayMode(.inline)
                .viewStateAlert(state: $viewState)
                .toolbar { formToolbar }
        }
    }
    
    private var formContent: some View {
        Form {
            energySection
            todaySection
            tomorrowSection
            notesSection
            disclaimerSection
        }
    }
    
    private var energySection: some View {
        Section {
            Text("How is your energy tonight?")
                .font(.subheadline)
            Picker("Energy", selection: $energyLevel) {
                ForEach(0...10, id: \.self) { value in
                    Text("\(value)").tag(value)
                }
            }
            .pickerStyle(.wheel)
            .frame(maxHeight: 120)
        } header: {
            Text("Energy (0–10)")
        }
    }
    
    private var todaySection: some View {
        Section("Today") {
            Toggle("I overdid activity today", isOn: $overdid)
            Picker("PEM / crash feeling", selection: $crashFeeling) {
                Text("Yes").tag(EnergyCheckIn.PEMCrash.yes)
                Text("Somewhat").tag(EnergyCheckIn.PEMCrash.somewhat)
                Text("No").tag(EnergyCheckIn.PEMCrash.no)
            }
        }
    }
    
    private var tomorrowSection: some View {
        Section("Tomorrow") {
            Picker("Gentle plan for tomorrow", selection: $tomorrowIntent) {
                Text("Rest").tag(EnergyCheckIn.PlannedIntensity.rest)
                Text("Light").tag(EnergyCheckIn.PlannedIntensity.light)
                Text("Normal").tag(EnergyCheckIn.PlannedIntensity.normal)
            }
            .pickerStyle(.segmented)
        }
    }
    
    private var notesSection: some View {
        Section("Notes") {
            TextField("Optional note for Coach", text: $note, axis: .vertical)
                .lineLimit(3...5)
        }
    }
    
    private var disclaimerSection: some View {
        Section {
            Text("This is self-management support, not medical advice.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
    
    @ToolbarContentBuilder private var formToolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Cancel") { dismiss() }
        }
        ToolbarItem(placement: .confirmationAction) {
            Button("Save", action: save)
        }
    }
    
    
    init(onComplete: @escaping (EveningCheckIn) async -> Void) {
        self.onComplete = onComplete
    }
    
    
    private func save() {
        Task {
            viewState = .processing
            let checkIn = EveningCheckIn(
                dayKey: CheckInStore.dayKey(for: .now),
                date: .now,
                energyLevel: energyLevel,
                overdid: overdid,
                pemCrash: crashFeeling,
                tomorrowIntent: tomorrowIntent,
                note: note.trimmingCharacters(in: .whitespacesAndNewlines)
            )
            await onComplete(checkIn)
            viewState = .idle
            dismiss()
        }
    }
}


struct EveningCheckIn: Hashable, Identifiable, Codable, Sendable {
    var id: String { dayKey }
    var dayKey: String
    var date: Date
    var energyLevel: Int
    var overdid: Bool
    var pemCrash: EnergyCheckIn.PEMCrash
    var tomorrowIntent: EnergyCheckIn.PlannedIntensity
    var note: String
    
    
    var summaryLine: String {
        var parts = [
            "\(dayKey) evening e=\(energyLevel)/10",
            overdid ? "overdid" : "paced",
            "PEM \(pemCrash.rawValue)",
            "tomorrow \(tomorrowIntent.rawValue)"
        ]
        if !note.isEmpty {
            parts.append("note")
        }
        return parts.joined(separator: " · ")
    }
}
