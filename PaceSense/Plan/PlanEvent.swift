//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation


/// How Plan presents its calendar.
enum PlanDisplayMode: String, CaseIterable, Identifiable {
    case day
    case week
    
    var id: String { rawValue }
    
    var title: String {
        switch self {
        case .day: "Today"
        case .week: "Week"
        }
    }
}


/// User-created Plan calendar event (exercise, appointment, custom).
struct PlanEvent: Identifiable, Codable, Hashable, Sendable {
    enum Kind: String, Codable, Sendable, CaseIterable, Identifiable {
        case exercise
        case appointment
        case custom
        
        var id: String { rawValue }
        
        var label: String {
            switch self {
            case .exercise: "Exercise"
            case .appointment: "Appointment"
            case .custom: "Custom"
            }
        }
        
        var systemImage: String {
            switch self {
            case .exercise: "figure.run"
            case .appointment: "calendar"
            case .custom: "mappin.and.ellipse"
            }
        }
    }
    
    
    enum ExerciseType: String, Codable, Sendable, CaseIterable, Identifiable {
        case walk, run, bike, swim, yoga, strength, stretch, other
        
        var id: String { rawValue }
        
        var label: String {
            switch self {
            case .walk: "Walk"
            case .run: "Run"
            case .bike: "Bike"
            case .swim: "Swim"
            case .yoga: "Yoga"
            case .strength: "Strength"
            case .stretch: "Stretch"
            case .other: "Other"
            }
        }
    }
    
    
    enum Recurrence: String, Codable, Sendable, CaseIterable, Identifiable {
        case none
        case daily
        case weekdays
        case weekly
        
        var id: String { rawValue }
        
        var label: String {
            switch self {
            case .none: "Does not repeat"
            case .daily: "Every day"
            case .weekdays: "Weekdays"
            case .weekly: "Weekly"
            }
        }
    }
    
    
    var id: UUID
    var title: String
    var kind: Kind
    var exerciseType: ExerciseType?
    /// Local start time components (hour/minute) plus the first occurrence day.
    var start: Date
    var durationMinutes: Int
    var recurrence: Recurrence
    var notes: String
    var createdAt: Date
    /// EventKit identifier when exported to the PaceSense phone calendar.
    var eventKitIdentifier: String?
    
    
    init(
        id: UUID = UUID(),
        title: String,
        kind: Kind,
        exerciseType: ExerciseType? = nil,
        start: Date,
        durationMinutes: Int,
        recurrence: Recurrence = .none,
        notes: String = "",
        createdAt: Date = .now,
        eventKitIdentifier: String? = nil
    ) {
        self.id = id
        self.title = title
        self.kind = kind
        self.exerciseType = exerciseType
        self.start = start
        self.durationMinutes = durationMinutes
        self.recurrence = recurrence
        self.notes = notes
        self.createdAt = createdAt
        self.eventKitIdentifier = eventKitIdentifier
    }
    
    
    var end: Date {
        start.addingTimeInterval(TimeInterval(durationMinutes * 60))
    }
}


/// A concrete occurrence of a ``PlanEvent`` on a given day.
struct PlanOccurrence: Identifiable, Hashable, Sendable {
    var id: String
    var eventID: UUID
    var title: String
    var kind: PlanEvent.Kind
    var exerciseType: PlanEvent.ExerciseType?
    var start: Date
    var durationMinutes: Int
    var estimatedEnergyCost: Int
    var notes: String
    
    
    var end: Date {
        start.addingTimeInterval(TimeInterval(durationMinutes * 60))
    }
}


/// Rule-based energy cost estimate for planned exercise (not clinical VO₂ math).
enum ExerciseEnergyEstimator {
    /// Rough “energy points” on a 0–100 day scale, mapped toward step-budget language.
    static func estimatedCost(
        type: PlanEvent.ExerciseType?,
        durationMinutes: Int
    ) -> Int {
        let intensity: Double = switch type {
        case .walk, .stretch, .yoga, .none: 0.6
        case .bike, .other: 1.0
        case .swim, .strength: 1.2
        case .run: 1.5
        }
        let minutes = Double(max(durationMinutes, 1))
        return Int((minutes * intensity * 8).rounded()) // ~8 “points” per moderate minute
    }
    
    
    /// Soft warning when planned exercise cost is large vs remaining step budget headroom.
    static func warningMessage(
        cost: Int,
        stepBudget: Int,
        stepsToday: Int
    ) -> String? {
        let remaining = max(stepBudget - stepsToday, 0)
        // Map energy points roughly onto steps: 1 point ≈ 12 steps of demand.
        let impliedSteps = cost * 12
        guard impliedSteps > remaining + max(stepBudget / 5, 200) else {
            return nil
        }
        return "This looks heavy versus today’s remaining budget (~\(remaining) steps left). You can still add it — consider shortening or asking Coach about a gentler option."
    }
}


extension PlanEvent.Kind {
    init(coachKind: String) {
        switch coachKind.lowercased() {
        case "exercise", "movement":
            self = .exercise
        case "appointment":
            self = .appointment
        default:
            self = .custom
        }
    }
}
