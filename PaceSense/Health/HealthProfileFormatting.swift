//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation
import HealthKit
import SpeziHealthKit


enum HealthProfileFormatting {
    static func summaryLine(
        dateOfBirth: Date?,
        bodyMass: HKQuantitySample?,
        height: HKQuantitySample?
    ) -> String? {
        var parts: [String] = []
        
        if let dateOfBirth,
           let age = Calendar.current.dateComponents([.year], from: dateOfBirth, to: .now).year,
           age > 0 {
            parts.append("age \(age)")
        }
        
        if let bodyMass {
            let kg = bodyMass.quantity.doubleValue(for: .gramUnit(with: .kilo))
            parts.append("weight \(kg.formatted(.number.precision(.fractionLength(0...1)))) kg")
        }
        
        if let height {
            let cm = height.quantity.doubleValue(for: .meterUnit(with: .centi))
            parts.append("height \(cm.formatted(.number.precision(.fractionLength(0...1)))) cm")
        }
        
        guard !parts.isEmpty else {
            return nil
        }
        return parts.joined(separator: ", ")
    }
}
