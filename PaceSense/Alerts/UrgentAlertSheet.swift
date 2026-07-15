//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import SwiftUI
import UIKit


struct UrgentAlertSheet: View {
    let alert: PaceSenseAlert
    
    @Environment(AlertCenterStore.self) private var alertCenter
    @Environment(CareContactStore.self) private var careContacts
    @Environment(\.dismiss) private var dismiss
    
    
    private var callableContacts: [CareContact] {
        careContacts.contacts.filter { contact in
            let phone = contact.phone.trimmingCharacters(in: .whitespacesAndNewlines)
            return !phone.isEmpty
        }
    }
    
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    Text(alert.message)
                        .font(.body)
                        .foregroundStyle(.secondary)
                    emergencySection
                    if !callableContacts.isEmpty {
                        contactsSection
                    }
                    disclaimer
                }
                .padding()
            }
            .navigationTitle("Needs attention")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Dismiss") {
                        alertCenter.dismiss(alert)
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .interactiveDismissDisabled(alert.isUrgent)
    }
    
    
    private var header: some View {
        HStack(spacing: 12) {
            Image(systemName: alert.systemImage)
                .font(.largeTitle)
                .foregroundStyle(.red)
            VStack(alignment: .leading, spacing: 4) {
                Text(alert.title)
                    .font(.title3.weight(.semibold))
                Text("Recorded \(alert.createdAt.formatted(date: .omitted, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
    
    
    private var emergencySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Emergency")
                .font(.headline)
            callButton(title: "Call 911", subtitle: "Emergency services", number: "911", prominent: true)
            callButton(title: "Call 988", subtitle: "Suicide & Crisis Lifeline", number: "988")
        }
    }
    
    
    private var contactsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Your care contacts")
                .font(.headline)
            ForEach(callableContacts) { contact in
                let phone = contact.phone.trimmingCharacters(in: .whitespacesAndNewlines)
                callButton(
                    title: "Call \(contact.displayName)",
                    subtitle: contact.title.isEmpty ? contact.organization : contact.title,
                    number: phone
                )
            }
        }
    }
    
    
    private var disclaimer: some View {
        Text("PaceSense does not place calls for you. If you are in immediate danger, use emergency services.")
            .font(.caption2)
            .foregroundStyle(.secondary)
    }
    
    
    private func callButton(title: String, subtitle: String, number: String, prominent: Bool = false) -> some View {
        Button {
            openPhone(number)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "phone.fill")
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(prominent ? Color.red.opacity(0.12) : Color.accentColor.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
    
    
    private func openPhone(_ number: String) {
        let digits = number.filter { $0.isNumber || $0 == "+" }
        guard let url = URL(string: "tel://\(digits)") else { return }
        UIApplication.shared.open(url)
    }
}
