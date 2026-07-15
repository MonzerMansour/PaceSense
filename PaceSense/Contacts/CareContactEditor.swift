//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


/// Form to set up or edit a care contact’s name, phone, and email.
struct CareContactEditor: View {
    @Environment(\.dismiss) private var dismiss
    
    @State private var draft: CareContact
    private let isNew: Bool
    private let onSave: (CareContact) -> Void
    
    private var canSave: Bool {
        let hasName = !draft.givenName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !draft.familyName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasContact = !draft.phone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !draft.email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return hasName && hasContact
    }
    
    
    var body: some View {
        NavigationStack {
            Form {
                identitySection
                reachabilitySection
                if draft.kind != .crisis {
                    weeklySummarySection
                }
            }
            .navigationTitle(isNew ? "New Contact" : "Edit Contact")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                editorToolbar
            }
        }
    }
    
    private var identitySection: some View {
        Section {
            TextField("First name", text: $draft.givenName)
                .textContentType(.givenName)
            TextField("Last name", text: $draft.familyName)
                .textContentType(.familyName)
            TextField("Role", text: $draft.title)
            TextField("Organization", text: $draft.organization)
                .textContentType(.organizationName)
        } header: {
            Text("Identity")
        }
    }
    
    private var reachabilitySection: some View {
        Section {
            TextField("Phone", text: $draft.phone)
                .keyboardType(.phonePad)
                .textContentType(.telephoneNumber)
            TextField("Email", text: $draft.email)
                .keyboardType(.emailAddress)
                .textContentType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Toggle("Prefer text messages", isOn: $draft.prefersText)
        } header: {
            Text("How to reach them")
        } footer: {
            Text("Add at least a phone number or email. After saving, Call, Text, and Email actions appear on the contact card.")
        }
    }
    
    private var weeklySummarySection: some View {
        Section {
            Toggle("Receive weekly pacing summaries", isOn: $draft.receivesWeeklySummary)
        } header: {
            Text("Sharing")
        } footer: {
            Text("When enabled, this contact is selected by default when you share a weekly summary from Care Contacts or Dashboard.")
        }
    }
    
    @ToolbarContentBuilder private var editorToolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Cancel") {
                dismiss()
            }
        }
        ToolbarItem(placement: .confirmationAction) {
            Button("Save") {
                onSave(draft)
                dismiss()
            }
            .disabled(!canSave)
        }
    }
    
    
    init(contact: CareContact, isNew: Bool = false, onSave: @escaping (CareContact) -> Void) {
        self._draft = State(initialValue: contact)
        self.isNew = isNew
        self.onSave = onSave
    }
    
    
    static func blankCustom() -> CareContact {
        CareContact(
            id: UUID(),
            kind: .custom,
            givenName: "",
            familyName: "",
            title: "Custom contact",
            organization: "",
            phone: "",
            email: "",
            prefersText: false,
            systemImage: "person.crop.circle",
            setupHint: "Add a name and phone or email for this contact.",
            receivesWeeklySummary: false
        )
    }
}
