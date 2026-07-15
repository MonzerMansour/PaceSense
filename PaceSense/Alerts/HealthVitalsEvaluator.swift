//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation


/// Transparent demo thresholds — not clinical advice.
enum HealthVitalsEvaluator {
    enum Thresholds {
        static let heartRateHigh: Double = 120
        static let systolicHigh: Double = 140
        static let diastolicHigh: Double = 90
        static let glucoseHighMGDL: Double = 180
        static let glucoseLowMGDL: Double = 70
    }
    
    
    static func evaluateHeartRate(_ bpm: Double) -> PaceSenseAlert? {
        guard bpm >= Thresholds.heartRateHigh else { return nil }
        let rounded = Int(bpm.rounded())
        return PaceSenseAlert(
            kind: .heartRateHigh,
            title: "Heart rate elevated",
            message: "Latest reading is \(rounded) bpm. If you feel unwell, contact emergency services or someone on your care list.",
            isUrgent: true
        )
    }
    
    
    static func evaluateBloodPressure(systolic: Double, diastolic: Double) -> PaceSenseAlert? {
        let high = systolic >= Thresholds.systolicHigh || diastolic >= Thresholds.diastolicHigh
        guard high else { return nil }
        let sys = Int(systolic.rounded())
        let dia = Int(diastolic.rounded())
        return PaceSenseAlert(
            kind: .bloodPressureHigh,
            title: "Blood pressure elevated",
            message: "Latest reading is \(sys)/\(dia) mmHg. Consider reaching out to your care team or emergency services if symptoms are severe.",
            isUrgent: true
        )
    }
    
    
    static func evaluateGlucoseMGDL(_ value: Double) -> PaceSenseAlert? {
        if value >= Thresholds.glucoseHighMGDL {
            let rounded = Int(value.rounded())
            return PaceSenseAlert(
                kind: .bloodGlucoseHigh,
                title: "Blood glucose high",
                message: "Latest reading is \(rounded) mg/dL. Follow your clinician’s plan or contact support if you feel unwell.",
                isUrgent: true
            )
        }
        if value <= Thresholds.glucoseLowMGDL {
            let rounded = Int(value.rounded())
            return PaceSenseAlert(
                kind: .bloodGlucoseLow,
                title: "Blood glucose low",
                message: "Latest reading is \(rounded) mg/dL. Treat per your plan and contact help if symptoms persist.",
                isUrgent: true
            )
        }
        return nil
    }
    
    
    static func medicationDue(slot: DoseSlot) -> PaceSenseAlert {
        let when = slot.scheduledAt.formatted(date: .omitted, time: .shortened)
        return PaceSenseAlert(
            kind: .medicationDue,
            title: "Medicine reminder",
            message: "\(slot.title) at \(when). \(slot.detail)",
            isUrgent: false
        )
    }
    
    
    static func movementBelowGoal(steps: Int, goal: Int) -> PaceSenseAlert {
        PaceSenseAlert(
            kind: .movementBelowGoal,
            title: "Gentle movement nudge",
            message: "You’re at \(steps) steps with a \(goal) goal today. A short, easy walk inside your ceiling can help pacing.",
            isUrgent: false
        )
    }
}
