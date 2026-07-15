//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


struct MedicationEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(MedicationStore.self) private var medicationStore
    
    private let existing: Medication?
    
    @State private var name = ""
    @State private var intervalOption: IntervalOption = .daily
    @State private var preferredTime = Calendar.current.date(
        bySettingHour: 8,
        minute: 0,
        second: 0,
        of: .now
    ) ?? .now
    @State private var useLastTaken = false
    @State private var lastTaken = Date.now
    @State private var notes = ""
    
    
    enum IntervalOption: String, CaseIterable, Identifiable {
        case every4, every6, every8, every9, every12, daily, every48
        
        var id: String { rawValue }
        
        var hours: Double {
            switch self {
            case .every4: 4
            case .every6: 6
            case .every8: 8
            case .every9: 9
            case .every12: 12
            case .daily: 24
            case .every48: 48
            }
        }
        
        var label: String {
            switch self {
            case .every4: "Every 4 hours"
            case .every6: "Every 6 hours"
            case .every8: "Every 8 hours"
            case .every9: "Every 9 hours"
            case .every12: "Every 12 hours"
            case .daily: "Once daily"
            case .every48: "Every 48 hours"
            }
        }
        
        static func matching(hours: Double) -> IntervalOption {
            allCases.first { abs($0.hours - hours) < 0.01 } ?? .daily
        }
    }
    
    
    var body: some View {
        Form {
            medicineSection
            intervalSection
            baselineSection
            notesSection
            if !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Section("Preview") {
                    Text(previewText)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle(existing == nil ? "Add medicine" : "Edit medicine")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .onAppear(perform: populate)
    }
    
    
    private var medicineSection: some View {
        Section {
            TextField("Medicine name", text: $name)
            Text("PaceSense helps you remember — it does not give dosing advice. Follow your clinician or label.")
                .font(.caption)
                .foregroundStyle(.secondary)
        } header: {
            Text("Medicine")
        }
    }
    
    
    private var intervalSection: some View {
        Section("How often") {
            Picker("Interval", selection: $intervalOption) {
                ForEach(IntervalOption.allCases) { option in
                    Text(option.label).tag(option)
                }
            }
            Text("Odd intervals (like every 9 hours) roll forward from your last dose or preferred start, then shift away from overnight hours.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
    
    
    private var baselineSection: some View {
        Section("Baseline time") {
            DatePicker("Usual / first time of day", selection: $preferredTime, displayedComponents: .hourAndMinute)
            Toggle("I know when I last took it", isOn: $useLastTaken)
            if useLastTaken {
                DatePicker("Last taken", selection: $lastTaken)
            }
        }
    }
    
    
    private var notesSection: some View {
        Section("Notes (optional)") {
            TextField("e.g. with food", text: $notes, axis: .vertical)
                .lineLimit(2...4)
        }
    }
    
    
    private var previewText: String {
        let draft = makeMedication()
        let next = MedicationScheduleEngine.plannedDoses(for: draft, horizonDays: 2).prefix(3)
        if next.isEmpty {
            return "Add details to preview the next doses."
        }
        let lines = next.map { $0.scheduledAt.formatted(date: .abbreviated, time: .shortened) }
        return "Next doses: " + lines.joined(separator: " · ")
    }
    
    
    init(existing: Medication? = nil) {
        self.existing = existing
    }
    
    
    private func populate() {
        guard let existing else { return }
        name = existing.name
        intervalOption = .matching(hours: existing.intervalHours)
        var components = DateComponents()
        components.hour = existing.preferredHour
        components.minute = existing.preferredMinute
        preferredTime = Calendar.current.date(from: components) ?? preferredTime
        if let lastTaken = existing.lastTaken {
            useLastTaken = true
            self.lastTaken = lastTaken
        }
        notes = existing.notes
    }
    
    
    private func makeMedication() -> Medication {
        let hour = Calendar.current.component(.hour, from: preferredTime)
        let minute = Calendar.current.component(.minute, from: preferredTime)
        return Medication(
            id: existing?.id ?? UUID(),
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            intervalHours: intervalOption.hours,
            preferredHour: hour,
            preferredMinute: minute,
            lastTaken: useLastTaken ? lastTaken : existing?.lastTaken,
            notes: notes.trimmingCharacters(in: .whitespacesAndNewlines),
            createdAt: existing?.createdAt ?? .now
        )
    }
    
    
    private func save() {
        medicationStore.upsert(makeMedication())
        dismiss()
    }
}
