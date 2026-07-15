//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation
import SwiftUI


/// How a day’s steps compare to the daily goal–ceiling range (and optional HR).
enum DayPaceStatus: String, Sendable {
    case noData
    case belowGoal
    case inRange
    case overBudget
    
    
    var color: Color {
        switch self {
        case .noData: .gray.opacity(0.35)
        case .belowGoal: .yellow
        case .inRange: .green
        case .overBudget: .red
        }
    }
    
    
    var legendTitle: String {
        switch self {
        case .noData: "No data"
        case .belowGoal: "Below goal"
        case .inRange: "In range"
        case .overBudget: "Over ceiling"
        }
    }
    
    
    static func status(
        steps: Int?,
        goal: Int,
        budget: Int,
        averageHeartRate: Double? = nil
    ) -> DayPaceStatus {
        let stepCount = steps ?? 0
        let hasSteps = stepCount > 0
        let hasHR = averageHeartRate != nil && (averageHeartRate ?? 0) > 0
        guard hasSteps || hasHR else {
            return .noData
        }
        
        if hasSteps {
            if stepCount > budget {
                return .overBudget
            }
            if stepCount < goal {
                return .belowGoal
            }
            return .inRange
        }
        
        if let averageHeartRate, averageHeartRate >= 110 {
            return .overBudget
        }
        if let averageHeartRate, averageHeartRate >= 100 {
            return .belowGoal
        }
        return .noData
    }
}


struct DayActivityPoint: Identifiable, Hashable, Sendable {
    var id: String { dayKey }
    let dayKey: String
    let date: Date
    let steps: Int?
    let goal: Int
    let budget: Int
    let averageHeartRate: Double?
    
    var status: DayPaceStatus {
        DayPaceStatus.status(steps: steps, goal: goal, budget: budget, averageHeartRate: averageHeartRate)
    }
}


enum WeeklyPaceSummary {
    /// Rule-based “AI-style” weekly narrative used when no live Coach call is available.
    static func localNarrative(
        points: [DayActivityPoint],
        energyByDay: [String: Int],
        healthProfileLine: String?
    ) -> String {
        let withSteps = points.filter { ($0.steps ?? 0) > 0 }
        guard !withSteps.isEmpty else {
            return "AI week peek: complete a few check-ins and let steps sync — I’ll summarize patterns here."
        }
        
        let inRange = withSteps.filter { $0.status == .inRange }.count
        let below = withSteps.filter { $0.status == .belowGoal }.count
        let over = withSteps.filter { $0.status == .overBudget }.count
        let avgEnergy = energyByDay.values.isEmpty
            ? nil
            : Double(energyByDay.values.reduce(0, +)) / Double(energyByDay.values.count)
        
        var parts: [String] = []
        parts.append(
            "AI week peek: \(withSteps.count) tracked days — \(inRange) in range, \(below) below goal, \(over) over ceiling."
        )
        
        if over >= 2 {
            parts.append("Several over-ceiling days suggest banking a lighter plan after high-step days.")
        } else if inRange >= max(withSteps.count - 1, 1) {
            parts.append("Most days stayed in your goal–ceiling band — keep protecting rest windows.")
        } else if below >= 2 {
            parts.append("A few low-movement days — gentle activity inside your range can help avoid boom–bust.")
        } else {
            parts.append("Mixed pacing week — watch yellow days; small extras can tip you into red.")
        }
        
        if let avgEnergy {
            let rounded = avgEnergy.formatted(.number.precision(.fractionLength(0...1)))
            parts.append("Average check-in energy was about \(rounded)/10.")
        }
        
        if let healthProfileLine, !healthProfileLine.isEmpty {
            parts.append("Profile context: \(healthProfileLine).")
        }
        
        return parts.joined(separator: " ")
    }
}
