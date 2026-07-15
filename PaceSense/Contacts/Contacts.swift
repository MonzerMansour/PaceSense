//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SpeziAccount
import SpeziContact
import SwiftUI


/// Shared contacts list without an outer NavigationStack (safe for push or sheet).
struct ContactsContent: View {
    @Environment(Account.self) private var account: Account?
    @Environment(CareContactStore.self) private var contactStore
    @Environment(CheckInStore.self) private var checkInStore
    
    @Binding private var presentingAccount: Bool
    
    @State private var editorTarget: EditorTarget?
    @State private var presentingWeeklyShare = false
    
    
    private var weeklySummaryText: String {
        WeeklySummaryShareBuilder.messageFromCheckIns(checkInStore.recent(days: 7))
    }
    
    
    var body: some View {
        List {
            weeklyShareSection
            ForEach(contactStore.contacts) { contact in
                CareContactRow(
                    contact: contact,
                    onEdit: { editorTarget = .edit(contact) },
                    onDelete: { contactStore.delete(contact) },
                    onWeeklySummaryChange: { enabled in
                        contactStore.setReceivesWeeklySummary(enabled, for: contact.id)
                    }
                )
            }
        }
        .navigationTitle("Care Contacts")
        .toolbar {
            contactsToolbar
        }
        .sheet(item: $editorTarget) { target in
            CareContactEditor(contact: target.contact, isNew: target.isNew) { saved in
                contactStore.upsert(saved)
            }
        }
        .sheet(isPresented: $presentingWeeklyShare) {
            WeeklySummaryShareView(summaryText: weeklySummaryText)
        }
    }
    
    private var weeklyShareSection: some View {
        Section {
            Button {
                presentingWeeklyShare = true
            } label: {
                Label("Share weekly summary…", systemImage: "square.and.arrow.up")
            }
            
            if contactStore.weeklySummaryRecipients.isEmpty {
                Text("Turn on “Weekly summaries” on a contact below, or choose recipients when you share.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                Text(recipientNamesLine)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("Weekly pacing")
        }
    }
    
    private var recipientNamesLine: String {
        let names = contactStore.weeklySummaryRecipients.map(\.displayName)
        return "Default recipients: \(names.joined(separator: ", "))"
    }
    
    @ToolbarContentBuilder private var contactsToolbar: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button {
                editorTarget = .add
            } label: {
                Label("Add Contact", systemImage: "plus")
            }
        }
        if account != nil {
            ToolbarItem(placement: .primaryAction) {
                AccountButton(isPresented: $presentingAccount)
            }
        }
    }
    
    
    init(presentingAccount: Binding<Bool>) {
        self._presentingAccount = presentingAccount
    }
}


private struct CareContactRow: View {
    let contact: CareContact
    let onEdit: () -> Void
    let onDelete: () -> Void
    let onWeeklySummaryChange: (Bool) -> Void
    
    
    var body: some View {
        Section {
            contactCard
            if contact.isEditable && contact.isConfigured {
                Toggle(
                    "Weekly summaries",
                    isOn: Binding(
                        get: { contact.receivesWeeklySummary },
                        set: onWeeklySummaryChange
                    )
                )
            }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            deleteAction
        }
        .contextMenu {
            if contact.isEditable {
                Button("Edit", systemImage: "pencil") {
                    onEdit()
                }
            }
            deleteAction
        }
    }
    
    private var contactCard: some View {
        ZStack(alignment: .topTrailing) {
            ContactView(contact: contact.asSpeziContact())
                .buttonStyle(.plain)
            
            if contact.isEditable {
                Button {
                    onEdit()
                } label: {
                    Image(systemName: "pencil")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(8)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .accessibilityLabel(contact.isConfigured ? "Edit contact" : "Set up contact")
            }
        }
    }
    
    @ViewBuilder private var deleteAction: some View {
        if contact.canDelete {
            Button("Delete", systemImage: "trash", role: .destructive) {
                onDelete()
            }
        }
    }
}


private enum EditorTarget: Identifiable {
    case add
    case edit(CareContact)
    
    var id: String {
        switch self {
        case .add:
            "add"
        case let .edit(contact):
            contact.id.uuidString
        }
    }
    
    var isNew: Bool {
        if case .add = self {
            true
        } else {
            false
        }
    }
    
    var contact: CareContact {
        switch self {
        case .add:
            CareContactEditor.blankCustom()
        case let .edit(contact):
            contact
        }
    }
}


/// Standalone contacts screen with its own navigation stack (Account overview).
struct Contacts: View {
    @Binding private var presentingAccount: Bool
    
    
    var body: some View {
        NavigationStack {
            ContactsContent(presentingAccount: $presentingAccount)
        }
    }
    
    
    init(presentingAccount: Binding<Bool>) {
        self._presentingAccount = presentingAccount
    }
}


#Preview {
    NavigationStack {
        ContactsContent(presentingAccount: .constant(false))
    }
    .previewWith(standard: PaceSenseStandard()) {
        CareContactStore()
        CheckInStore()
    }
}
