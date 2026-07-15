//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation
import Observation
import Spezi


/// Local persistence for editable care contacts.
@Observable
final class CareContactStore: Module, DefaultInitializable, EnvironmentAccessible {
    private static let storageKey = "pacesense.careContacts"
    
    @MainActor private(set) var contacts: [CareContact] = CareContact.defaults()
    
    @MainActor var shareableContacts: [CareContact] {
        contacts.filter(\.canReceiveWeeklySummary)
    }
    
    @MainActor var weeklySummaryRecipients: [CareContact] {
        shareableContacts.filter(\.receivesWeeklySummary)
    }
    
    
    init() {}
    
    
    func configure() {
        _Concurrency.Task { @MainActor in
            load()
        }
    }
    
    
    @MainActor
    func upsert(_ contact: CareContact) {
        if let index = contacts.firstIndex(where: { $0.id == contact.id }) {
            contacts[index] = contact
        } else if let crisisIndex = contacts.firstIndex(where: { $0.kind == .crisis }) {
            contacts.insert(contact, at: crisisIndex)
        } else {
            contacts.append(contact)
        }
        save()
    }
    
    
    @MainActor
    func delete(_ contact: CareContact) {
        guard contact.canDelete else {
            return
        }
        contacts.removeAll { $0.id == contact.id }
        save()
    }
    
    
    @MainActor
    func setReceivesWeeklySummary(_ receives: Bool, for contactID: UUID) {
        guard let index = contacts.firstIndex(where: { $0.id == contactID }),
              contacts[index].isEditable else {
            return
        }
        contacts[index].receivesWeeklySummary = receives
        save()
    }
    
    
    @MainActor
    private func load() {
        guard let data = UserDefaults.standard.data(forKey: Self.storageKey),
              let decoded = try? JSONDecoder().decode([CareContact].self, from: data),
              !decoded.isEmpty else {
            contacts = CareContact.defaults()
            return
        }
        contacts = mergeWithDefaults(decoded)
    }
    
    
    @MainActor
    private func save() {
        guard let data = try? JSONEncoder().encode(contacts) else {
            return
        }
        UserDefaults.standard.set(data, forKey: Self.storageKey)
    }
    
    
    /// Ensures fixed defaults still exist after schema/order changes while preserving user edits.
    private func mergeWithDefaults(_ stored: [CareContact]) -> [CareContact] {
        let defaults = CareContact.defaults()
        var byID = Dictionary(uniqueKeysWithValues: stored.map { ($0.id, $0) })
        
        var merged: [CareContact] = []
        for preset in defaults where preset.kind != .custom {
            if let existing = byID.removeValue(forKey: preset.id) {
                if preset.kind == .crisis {
                    merged.append(preset)
                } else {
                    merged.append(existing)
                }
            } else if let existing = stored.first(where: { $0.kind == preset.kind && $0.kind != .custom }) {
                byID.removeValue(forKey: existing.id)
                if preset.kind == .crisis {
                    merged.append(preset)
                } else {
                    merged.append(existing)
                }
            } else {
                merged.append(preset)
            }
        }
        
        let customs = stored.filter { $0.kind == .custom }
        if let crisisIndex = merged.firstIndex(where: { $0.kind == .crisis }) {
            merged.insert(contentsOf: customs, at: crisisIndex)
        } else {
            merged.append(contentsOf: customs)
        }
        return merged
    }
}
