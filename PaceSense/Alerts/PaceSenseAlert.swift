//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation


enum PaceSenseAlertKind: String, Codable, Sendable {
    case heartRateHigh
    case bloodPressureHigh
    case bloodGlucoseHigh
    case bloodGlucoseLow
    case medicationDue
    case movementBelowGoal
    case general
}


struct PaceSenseAlert: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let createdAt: Date
    let kind: PaceSenseAlertKind
    let title: String
    let message: String
    let isUrgent: Bool
    var isRead: Bool
    var isDismissed: Bool
    
    
    init(
        id: UUID = UUID(),
        createdAt: Date = .now,
        kind: PaceSenseAlertKind,
        title: String,
        message: String,
        isUrgent: Bool,
        isRead: Bool = false,
        isDismissed: Bool = false
    ) {
        self.id = id
        self.createdAt = createdAt
        self.kind = kind
        self.title = title
        self.message = message
        self.isUrgent = isUrgent
        self.isRead = isRead
        self.isDismissed = isDismissed
    }
    
    
    var systemImage: String {
        switch kind {
        case .heartRateHigh: "heart.fill"
        case .bloodPressureHigh: "waveform.path.ecg"
        case .bloodGlucoseHigh, .bloodGlucoseLow: "drop.fill"
        case .medicationDue: "pills.fill"
        case .movementBelowGoal: "figure.walk"
        case .general: "bell.fill"
        }
    }
}
