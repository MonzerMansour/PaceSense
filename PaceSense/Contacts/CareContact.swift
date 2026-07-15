//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation
import SpeziContact
import SwiftUI


/// User-editable care contact stored locally.
struct CareContact: Codable, Identifiable, Hashable, Sendable {
    enum Kind: String, Codable, Sendable {
        case careTeam
        case caregiver
        case crisis
        case custom
    }
    
    
    var id: UUID
    var kind: Kind
    var givenName: String
    var familyName: String
    var title: String
    var organization: String
    var phone: String
    var email: String
    /// When true and a phone is present, prefer Text over Call for the primary phone action.
    var prefersText: Bool
    /// When true, this contact is included by default when sharing a weekly pacing summary.
    var receivesWeeklySummary: Bool
    var systemImage: String
    /// Shown only until the contact has phone or email filled in (ignored for crisis).
    var setupHint: String
    
    
    var displayName: String {
        PersonNameComponents(givenName: givenName, familyName: familyName)
            .formatted(.name(style: .long))
    }
    
    var isConfigured: Bool {
        switch kind {
        case .crisis:
            true
        case .careTeam, .caregiver, .custom:
            !phone.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                || !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }
    
    var isEditable: Bool {
        kind != .crisis
    }
    
    var canDelete: Bool {
        kind == .custom
    }
    
    /// Eligible to receive weekly summaries once they have phone or email on file.
    var canReceiveWeeklySummary: Bool {
        isEditable && isConfigured
    }
    
    var trimmedPhone: String {
        phone.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    var trimmedEmail: String {
        email.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    private var descriptionForDisplay: String? {
        switch kind {
        case .crisis:
            setupHint
        case .careTeam, .caregiver, .custom:
            isConfigured ? nil : setupHint
        }
    }
    
    private var crisisOptions: [ContactOption] {
        [
            .call("911"),
            .call("988"),
            ContactOption(
                image: Image(systemName: "safari.fill"),
                title: "988 Lifeline",
                action: {
                    if let url = URL(string: "https://988lifeline.org") {
                        UIApplication.shared.open(url)
                    }
                }
            )
        ]
    }
    
    
    init(
        id: UUID,
        kind: Kind,
        givenName: String,
        familyName: String,
        title: String,
        organization: String,
        phone: String,
        email: String,
        prefersText: Bool,
        systemImage: String,
        setupHint: String,
        receivesWeeklySummary: Bool = false
    ) {
        self.id = id
        self.kind = kind
        self.givenName = givenName
        self.familyName = familyName
        self.title = title
        self.organization = organization
        self.phone = phone
        self.email = email
        self.prefersText = prefersText
        self.systemImage = systemImage
        self.setupHint = setupHint
        self.receivesWeeklySummary = receivesWeeklySummary
    }
    
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        kind = try container.decode(Kind.self, forKey: .kind)
        givenName = try container.decode(String.self, forKey: .givenName)
        familyName = try container.decode(String.self, forKey: .familyName)
        title = try container.decode(String.self, forKey: .title)
        organization = try container.decode(String.self, forKey: .organization)
        phone = try container.decode(String.self, forKey: .phone)
        email = try container.decode(String.self, forKey: .email)
        prefersText = try container.decode(Bool.self, forKey: .prefersText)
        receivesWeeklySummary = try container.decodeIfPresent(Bool.self, forKey: .receivesWeeklySummary) ?? false
        systemImage = try container.decode(String.self, forKey: .systemImage)
        setupHint = try container.decode(String.self, forKey: .setupHint)
    }
    
    
    func asSpeziContact() -> Contact {
        Contact(
            id: id,
            name: PersonNameComponents(givenName: givenName, familyName: familyName),
            image: Image(systemName: systemImage),
            title: title.isEmpty ? nil : title,
            description: descriptionForDisplay,
            organization: organization.isEmpty ? nil : organization,
            contactOptions: contactOptions
        )
    }
    
    
    private var contactOptions: [ContactOption] {
        switch kind {
        case .crisis:
            crisisOptions
        case .careTeam, .caregiver, .custom:
            personalOptions
        }
    }
    
    private var personalOptions: [ContactOption] {
        guard isConfigured else {
            return []
        }
        
        var options: [ContactOption] = []
        
        if !trimmedPhone.isEmpty {
            if prefersText {
                options.append(.text(trimmedPhone))
                options.append(.call(trimmedPhone))
            } else {
                options.append(.call(trimmedPhone))
                options.append(.text(trimmedPhone))
            }
        }
        if !trimmedEmail.isEmpty {
            options.append(.email(addresses: [trimmedEmail]))
        }
        return options
    }
}


extension CareContact {
    static func defaults() -> [CareContact] {
        [
            CareContact(
                id: UUID(uuidString: "AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAA1") ?? UUID(),
                kind: .careTeam,
                givenName: "Care",
                familyName: "Team",
                title: "Clinician / care team",
                organization: "Your care team",
                phone: "",
                email: "",
                prefersText: false,
                systemImage: "stethoscope.circle",
                setupHint: "Add your clinic’s phone or email. PaceSense does not route messages to clinicians automatically.",
                receivesWeeklySummary: false
            ),
            CareContact(
                id: UUID(uuidString: "AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAA2") ?? UUID(),
                kind: .caregiver,
                givenName: "Caregiver",
                familyName: "Support",
                title: "Trusted caregiver",
                organization: "Personal support",
                phone: "",
                email: "",
                prefersText: true,
                systemImage: "person.2.circle",
                setupHint: "Add someone who helps with pacing and daily planning.",
                receivesWeeklySummary: true
            ),
            CareContact(
                id: UUID(uuidString: "AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAA3") ?? UUID(),
                kind: .crisis,
                givenName: "Crisis",
                familyName: "Resources",
                title: "Crisis / emergency",
                organization: "Emergency",
                phone: "911",
                email: "",
                prefersText: false,
                systemImage: "phone.circle",
                setupHint: """
                    For emergencies, call local emergency services. In the US, dial 911. \
                    For the 988 Suicide & Crisis Lifeline, call or text 988.
                    """,
                receivesWeeklySummary: false
            )
        ]
    }
}
