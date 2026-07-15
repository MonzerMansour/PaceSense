//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

@_spi(TestingSupport) import SpeziAccount
import SpeziViews
import SwiftUI


struct MedicationsView: View {
    @Environment(Account.self) private var account: Account?
    @Environment(MedicationStore.self) private var medicationStore
    @Binding private var presentingAccount: Bool
    
    @State private var presentingEditor = false
    @State private var editingMedication: Medication?
    
    
    var body: some View {
        NavigationStack {
            List {
                todaySection
                medicinesSection
                disclaimerSection
            }
            .navigationTitle("Meds")
            .toolbar { medsToolbar }
            .sheet(isPresented: $presentingEditor) {
                NavigationStack {
                    MedicationEditorView()
                }
            }
            .sheet(item: $editingMedication) { medication in
                NavigationStack {
                    MedicationEditorView(existing: medication)
                }
            }
        }
    }
    
    
    @ViewBuilder private var todaySection: some View {
        Section {
            if let next = medicationStore.nextSlot {
                nextCard(next)
            }
            
            if medicationStore.todaySlots.isEmpty {
                Text(medicationStore.medications.isEmpty
                      ? "Add a medicine to build today’s timeline."
                      : "No doses scheduled for today in your awake window.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(medicationStore.todaySlots) { slot in
                    timelineRow(slot)
                }
            }
        } header: {
            Text("Today’s timeline")
        } footer: {
            Text("Nearby doses are grouped so you can take compatible medicines together.")
        }
    }
    
    
    private var medicinesSection: some View {
        Section("Your medicines") {
            if medicationStore.medications.isEmpty {
                Button {
                    presentingEditor = true
                } label: {
                    Label("Add your first medicine", systemImage: "plus.circle.fill")
                }
            } else {
                ForEach(medicationStore.medications) { medication in
                    Button {
                        editingMedication = medication
                    } label: {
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
                        .padding(.vertical, 2)
                    }
                }
                .onDelete(perform: delete)
                
                Button {
                    presentingEditor = true
                } label: {
                    Label("Add medicine", systemImage: "plus")
                }
            }
        }
    }
    
    
    private var disclaimerSection: some View {
        Section {
            Text(
                "Reminders are for personal organization only. PaceSense does not verify interactions, "
                + "food rules, or clinical timing — follow your clinician and the medication label."
            )
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
    }
    
    
    @ToolbarContentBuilder private var medsToolbar: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button {
                presentingEditor = true
            } label: {
                Image(systemName: "plus")
            }
            .accessibilityLabel("Add medicine")
        }
        if account != nil {
            ToolbarItem(placement: .topBarTrailing) {
                AccountButton(isPresented: $presentingAccount)
            }
        }
    }
    
    
    init(presentingAccount: Binding<Bool>) {
        self._presentingAccount = presentingAccount
    }
    
    
    private func nextCard(_ slot: DoseSlot) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Up next", systemImage: "bell.fill")
                .font(.subheadline.weight(.semibold))
            Text(slot.title)
                .font(.title3.weight(.semibold))
            Text(relativeTime(until: slot.scheduledAt) + " · " + slot.scheduledAt.formatted(date: .omitted, time: .shortened))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(slot.detail)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
    
    
    private func timelineRow(_ slot: DoseSlot) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack {
                Text(slot.scheduledAt.formatted(date: .omitted, time: .shortened))
                    .font(.subheadline.monospacedDigit().weight(.semibold))
                if slot.scheduledAt < .now {
                    Text("due")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
            }
            .frame(width: 72, alignment: .leading)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(slot.title)
                    .font(.body.weight(.medium))
                Text(slot.detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer(minLength: 8)
            
            if slot.scheduledAt <= .now.addingTimeInterval(2 * 3600) {
                Button("Taken") {
                    medicationStore.markTaken(slot)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
        }
        .padding(.vertical, 4)
    }
    
    
    private func relativeTime(until date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: date, relativeTo: .now)
    }
    
    
    private func delete(at offsets: IndexSet) {
        for index in offsets {
            medicationStore.delete(medicationStore.medications[index])
        }
    }
}


#Preview {
    MedicationsView(presentingAccount: .constant(false))
        .previewWith {
            MedicationStore()
            AccountConfiguration(service: InMemoryAccountService())
        }
}
