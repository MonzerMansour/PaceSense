//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI


/// Pick which care contacts should get this week’s summary, then share via Messages, Mail, or the system sheet.
struct WeeklySummaryShareView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(CareContactStore.self) private var contactStore
    
    let summaryText: String
    
    @State private var selectedIDs: Set<UUID> = []
    @State private var didLoadSelection = false
    @State private var showCopiedNotice = false
    
    
    private var eligibleContacts: [CareContact] {
        contactStore.shareableContacts
    }
    
    private var selectedContacts: [CareContact] {
        eligibleContacts.filter { selectedIDs.contains($0.id) }
    }
    
    private var selectedEmails: [String] {
        selectedContacts.map(\.trimmedEmail).filter { !$0.isEmpty }
    }
    
    private var selectedPhones: [String] {
        selectedContacts.map(\.trimmedPhone).filter { !$0.isEmpty }
    }
    
    
    var body: some View {
        NavigationStack {
            List {
                previewSection
                recipientsSection
                shareActionsSection
            }
            .navigationTitle("Share Weekly Summary")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .onAppear(perform: loadDefaultSelectionIfNeeded)
            .alert("Copied", isPresented: $showCopiedNotice) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Summary copied. Paste it into a message to your selected contacts.")
            }
        }
    }
    
    
    private var previewSection: some View {
        Section("This week") {
            Text(summaryText)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
        }
    }
    
    private var recipientsSection: some View {
        Section {
            if eligibleContacts.isEmpty {
                Text("Set up a Care Team, Caregiver, or custom contact with a phone or email first.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(eligibleContacts) { contact in
                    recipientRow(contact)
                }
            }
        } header: {
            Text("Who should receive this?")
        } footer: {
            Text("Toggles also update each contact’s default for future weekly shares.")
        }
    }
    
    private var shareActionsSection: some View {
        Section {
            ShareLink(item: summaryText) {
                Label("Share via Apps…", systemImage: "square.and.arrow.up")
            }
            
            if !selectedEmails.isEmpty {
                Button {
                    openMail(to: selectedEmails)
                } label: {
                    Label("Email selected (\(selectedEmails.count))", systemImage: "envelope")
                }
            }
            
            if !selectedPhones.isEmpty {
                Button {
                    openMessages(to: selectedPhones)
                } label: {
                    Label("Text selected (\(selectedPhones.count))", systemImage: "message")
                }
            }
            
            Button {
                UIPasteboard.general.string = summaryText
                showCopiedNotice = true
            } label: {
                Label("Copy summary", systemImage: "doc.on.doc")
            }
        } header: {
            Text("Send")
        } footer: {
            Text("PaceSense opens your device’s Mail or Messages with the summary drafted. It does not send on your behalf automatically.")
        }
    }
    
    
    private func recipientRow(_ contact: CareContact) -> some View {
        Toggle(isOn: Binding(
            get: { selectedIDs.contains(contact.id) },
            set: { isOn in
                if isOn {
                    selectedIDs.insert(contact.id)
                } else {
                    selectedIDs.remove(contact.id)
                }
                contactStore.setReceivesWeeklySummary(isOn, for: contact.id)
            }
        )) {
            VStack(alignment: .leading, spacing: 2) {
                Text(contact.displayName)
                Text(recipientSubtitle(contact))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
    
    private func recipientSubtitle(_ contact: CareContact) -> String {
        var parts: [String] = []
        if !contact.trimmedPhone.isEmpty {
            parts.append(contact.trimmedPhone)
        }
        if !contact.trimmedEmail.isEmpty {
            parts.append(contact.trimmedEmail)
        }
        if parts.isEmpty {
            return contact.title
        }
        return parts.joined(separator: " · ")
    }
    
    private func loadDefaultSelectionIfNeeded() {
        guard !didLoadSelection else {
            return
        }
        didLoadSelection = true
        selectedIDs = Set(contactStore.weeklySummaryRecipients.map(\.id))
    }
    
    private func openMail(to emails: [String]) {
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = emails.joined(separator: ",")
        components.queryItems = [
            URLQueryItem(name: "subject", value: "PaceSense weekly pacing summary"),
            URLQueryItem(name: "body", value: summaryText)
        ]
        guard let url = components.url else {
            return
        }
        openURL(url)
    }
    
    private func openMessages(to phones: [String]) {
        var components = URLComponents()
        components.scheme = "sms"
        components.path = phones.joined(separator: ",")
        components.queryItems = [
            URLQueryItem(name: "body", value: summaryText)
        ]
        guard let url = components.url else {
            return
        }
        openURL(url)
    }
}


#Preview {
    WeeklySummaryShareView(summaryText: "Sample weekly summary for previews.")
        .previewWith(standard: PaceSenseStandard()) {
            CareContactStore()
        }
}
