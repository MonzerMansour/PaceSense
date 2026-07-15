//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation


/// Builds a plain-text weekly pacing summary suitable for Messages / Mail / system share.
enum WeeklySummaryShareBuilder {
    static func message(
        aiWeekSummary: String,
        weeklyInsightText: String,
        recentCheckIns: [EnergyCheckIn]
    ) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        let today = formatter.string(from: .now)
        
        var lines: [String] = [
            "PaceSense weekly pacing summary (\(today))",
            "",
            aiWeekSummary,
            "",
            weeklyInsightText
        ]
        
        if !recentCheckIns.isEmpty {
            lines.append("")
            lines.append("Recent energy check-ins:")
            for checkIn in recentCheckIns.prefix(7) {
                lines.append(
                    "• \(checkIn.dayKey): energy \(checkIn.energyLevel)/10, sleep \(checkIn.sleepHours.formatted(.number.precision(.fractionLength(0...1))))h, intensity \(checkIn.plannedIntensity.rawValue)"
                )
            }
        }
        
        lines.append("")
        lines.append(
            "Shared from PaceSense. This is self-management information only — not a diagnosis or medical advice."
        )
        return lines.joined(separator: "\n")
    }
    
    
    /// Lighter summary when only check-ins are available (e.g. Care Contacts without HealthKit in scope).
    static func messageFromCheckIns(_ checkIns: [EnergyCheckIn]) -> String {
        let recent = Array(checkIns.prefix(7))
        let energyByDay = Dictionary(uniqueKeysWithValues: recent.map { ($0.dayKey, $0.energyLevel) })
        let insight = PacingBudget.weeklyInsight(energyByDay: energyByDay, stepsByDay: [:])
        let narrative: String
        if recent.isEmpty {
            narrative = "No energy check-ins recorded in the last week yet."
        } else {
            let avg = Double(recent.map(\.energyLevel).reduce(0, +)) / Double(recent.count)
            let rounded = avg.formatted(.number.precision(.fractionLength(0...1)))
            narrative = "Last \(recent.count) check-in(s) average about \(rounded)/10 energy."
        }
        return message(
            aiWeekSummary: narrative,
            weeklyInsightText: insight,
            recentCheckIns: recent
        )
    }
}
