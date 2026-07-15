//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation


/// Parsed morning energy check-in used for budgeting and Coach context.
struct EnergyCheckIn: Hashable, Identifiable, Sendable {
    enum SleepQuality: String, Codable, Sendable {
        case poor, fair, good, great
    }
    
    enum PEMCrash: String, Codable, Sendable {
        case yes
        case somewhat
        case no // swiftlint:disable:this identifier_name
    }
    
    enum PlannedIntensity: String, Codable, Sendable {
        case rest, light, normal
    }
    
    
    var id: String { dayKey }
    /// Calendar day key `yyyy-MM-dd` in the user's current calendar/time zone.
    var dayKey: String
    var date: Date
    var energyLevel: Int
    /// Hours slept last night (0–14).
    var sleepHours: Double
    var pemCrash: PEMCrash
    var plannedIntensity: PlannedIntensity
    
    
    var sleepQuality: SleepQuality {
        Self.quality(fromHours: sleepHours)
    }
    
    
    var summaryLine: String {
        let hours = sleepHours.formatted(.number.precision(.fractionLength(0...1)))
        return "Energy \(energyLevel)/10, sleep \(hours)h (\(sleepQuality.rawValue)), PEM \(pemCrash.rawValue), plan \(plannedIntensity.rawValue)"
    }
    
    
    init(
        dayKey: String,
        date: Date,
        energyLevel: Int,
        sleepHours: Double,
        pemCrash: PEMCrash,
        plannedIntensity: PlannedIntensity
    ) {
        self.dayKey = dayKey
        self.date = date
        self.energyLevel = energyLevel
        self.sleepHours = sleepHours
        self.pemCrash = pemCrash
        self.plannedIntensity = plannedIntensity
    }
    
    
    static func quality(fromHours hours: Double) -> SleepQuality {
        switch hours {
        case ..<5: .poor
        case 5..<6.5: .fair
        case 6.5..<8.5: .good
        default: .great
        }
    }
    
    
    static func defaultHours(for quality: SleepQuality) -> Double {
        switch quality {
        case .poor: 4.5
        case .fair: 6
        case .good: 7.5
        case .great: 9
        }
    }
}


extension EnergyCheckIn: Codable {
    private enum CodingKeys: String, CodingKey {
        case dayKey, date, energyLevel, sleepHours, sleepQuality, pemCrash, plannedIntensity
    }
    
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        dayKey = try container.decode(String.self, forKey: .dayKey)
        date = try container.decode(Date.self, forKey: .date)
        energyLevel = try container.decode(Int.self, forKey: .energyLevel)
        pemCrash = try container.decode(PEMCrash.self, forKey: .pemCrash)
        plannedIntensity = try container.decode(PlannedIntensity.self, forKey: .plannedIntensity)
        
        if let hours = try container.decodeIfPresent(Double.self, forKey: .sleepHours) {
            sleepHours = hours
        } else if let quality = try container.decodeIfPresent(SleepQuality.self, forKey: .sleepQuality) {
            sleepHours = Self.defaultHours(for: quality)
        } else {
            sleepHours = 7
        }
    }
    
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(dayKey, forKey: .dayKey)
        try container.encode(date, forKey: .date)
        try container.encode(energyLevel, forKey: .energyLevel)
        try container.encode(sleepHours, forKey: .sleepHours)
        try container.encode(sleepQuality, forKey: .sleepQuality)
        try container.encode(pemCrash, forKey: .pemCrash)
        try container.encode(plannedIntensity, forKey: .plannedIntensity)
    }
}


enum PacingBudget {
    /// Default baseline when HealthKit history is unavailable (simulator / first launch).
    static let defaultBaselineSteps = 5_000
    /// Minimum daily movement target (paired with the step ceiling).
    static let defaultStepGoal = 1_000
    
    /// Rule-based step budget from yesterday's (or today's morning) check-in and a baseline step count.
    ///
    /// Multipliers are intentionally simple and transparent for demo / self-management — not clinical advice.
    static func suggestedSteps(
        checkIn: EnergyCheckIn?,
        baselineSteps: Int = defaultBaselineSteps
    ) -> Int {
        guard let checkIn else {
            return baselineSteps
        }
        
        var multiplier = 1.0
        
        switch checkIn.energyLevel {
        case ...3: multiplier *= 0.50
        case 4...6: multiplier *= 0.75
        case 7...8: multiplier *= 1.00
        default: multiplier *= 1.10
        }
        
        switch checkIn.pemCrash {
        case .yes: multiplier *= 0.55
        case .somewhat: multiplier *= 0.75
        case .no: break
        }
        
        switch checkIn.plannedIntensity {
        case .rest: multiplier *= 0.45
        case .light: multiplier *= 0.70
        case .normal: break
        }
        
        switch checkIn.sleepHours {
        case ..<5: multiplier *= 0.85
        case 5..<6.5: multiplier *= 0.95
        default: break
        }
        
        let budget = Int((Double(max(baselineSteps, 1_000)) * multiplier).rounded())
        return min(max(budget, 500), 20_000)
    }
    
    
    /// Minimum steps for the day — scales with the same check-in inputs as the ceiling.
    static func suggestedStepGoal(
        checkIn: EnergyCheckIn?,
        baselineSteps: Int = defaultBaselineSteps,
        baselineGoal: Int = defaultStepGoal
    ) -> Int {
        let budget = suggestedSteps(checkIn: checkIn, baselineSteps: baselineSteps)
        let fraction = Double(baselineGoal) / Double(max(baselineSteps, 1))
        let scaled = Int((Double(budget) * fraction).rounded())
        return min(max(scaled, 500), max(budget - 100, 500))
    }
    
    
    static func weeklyInsight(energyByDay: [String: Int], stepsByDay: [String: Int]) -> String {
        guard energyByDay.count >= 2, stepsByDay.count >= 2 else {
            return "Complete a few check-ins and let steps sync — PaceSense will surface a weekly pattern card here."
        }
        
        let sharedDays = Set(energyByDay.keys).intersection(stepsByDay.keys).sorted()
        guard sharedDays.count >= 2 else {
            return "Higher step days often matched lower next-day energy — keep watching your bank as more days fill in."
        }
        
        var highStepLowNextEnergy = 0
        var comparisons = 0
        for index in 0..<(sharedDays.count - 1) {
            let day = sharedDays[index]
            let next = sharedDays[index + 1]
            guard let steps = stepsByDay[day], let nextEnergy = energyByDay[next] else {
                continue
            }
            comparisons += 1
            let medianSteps = sharedDays.compactMap { stepsByDay[$0] }.sorted()
            let mid = medianSteps[medianSteps.count / 2]
            if steps >= mid && nextEnergy <= 5 {
                highStepLowNextEnergy += 1
            }
        }
        
        if comparisons > 0 && Double(highStepLowNextEnergy) / Double(comparisons) >= 0.4 {
            return "Higher step days often matched lower next-day energy. Consider a lighter budget after busy days."
        }
        return "Your recent weeks look steadier — keep protecting rest windows when energy dips below 5."
    }
}
