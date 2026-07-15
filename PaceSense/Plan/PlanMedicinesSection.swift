//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


/// Medicines list embedded on the Plan tab (former Meds tab content).
struct PlanMedicinesSection: View {
    @Environment(MedicationStore.self) private var medicationStore
    
    @Binding var editingMedication: Medication?
    
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Your medicines", systemImage: "pills.fill")
                .font(.headline)
                .padding(.horizontal)
            
            if let next = medicationStore.nextSlot {
                nextMedicineCard(next)
                    .padding(.horizontal)
            }
            
            if medicationStore.medications.isEmpty {
                ContentUnavailableView(
                    "No medicines yet",
                    systemImage: "pills",
                    description: Text("Tap + to add a medicine with reminders.")
                )
                .frame(minHeight: 120)
            } else {
                ForEach(medicationStore.medications) { medication in
                    medicineRow(medication)
                        .padding(.horizontal)
                }
            }
        }
        .padding(.top, 8)
    }
    
    
    private func nextMedicineCard(_ slot: DoseSlot) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Up next", systemImage: "bell.fill")
                .font(.subheadline.weight(.semibold))
            Text(slot.title)
                .font(.title3.weight(.semibold))
            Text(relativeTime(until: slot.scheduledAt) + " · " + slot.scheduledAt.formatted(date: .omitted, time: .shortened))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if slot.scheduledAt <= .now.addingTimeInterval(2 * 3600) {
                Button("Taken") {
                    medicationStore.markTaken(slot)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
    
    private func medicineRow(_ medication: Medication) -> some View {
        Button {
            editingMedication = medication
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(medication.name)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text("\(medication.intervalLabel) · usually \(medication.preferredTimeLabel)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if let last = medication.lastTaken {
                        Text("Last taken \(last.formatted(date: .abbreviated, time: .shortened))")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .padding()
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button("Edit", systemImage: "pencil") {
                editingMedication = medication
            }
            Button("Delete", systemImage: "trash", role: .destructive) {
                medicationStore.delete(medication)
            }
        }
    }
    
    private func relativeTime(until date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: date, relativeTo: .now)
    }
}
