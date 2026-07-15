//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import HealthKit
import SpeziHealthKit
import SwiftUI


struct DashboardHealthVitalsSnapshot {
    let stepsToday: Int
    let stepGoal: Int
    let latestHeartRate: Int?
    let latestSystolic: HKQuantitySample?
    let latestDiastolic: HKQuantitySample?
    let latestGlucose: HKQuantitySample?
    
    
    var evaluationToken: String {
        let hr = latestHeartRate.map(String.init) ?? ""
        let sys = latestSystolic.map { "\($0.quantity)" } ?? ""
        let dia = latestDiastolic.map { "\($0.quantity)" } ?? ""
        let glucose = latestGlucose.map { "\($0.quantity)" } ?? ""
        return "\(stepsToday)-\(hr)-\(sys)-\(dia)-\(glucose)"
    }
}


enum DashboardHealthAlertEvaluator {
    @MainActor
    static func evaluate(
        snapshot: DashboardHealthVitalsSnapshot,
        alertCenter: AlertCenterStore,
        medicationStore: MedicationStore
    ) {
        let glucoseUnit = SampleType<HKQuantitySample>.bloodGlucose.displayUnit
        let systolicUnit = SampleType<HKQuantitySample>.bloodPressureSystolic.displayUnit
        let diastolicUnit = SampleType<HKQuantitySample>.bloodPressureDiastolic.displayUnit
        
        alertCenter.ingestVitals(
            heartRate: snapshot.latestHeartRate.map(Double.init),
            systolic: snapshot.latestSystolic.map { $0.quantity.doubleValue(for: systolicUnit) },
            diastolic: snapshot.latestDiastolic.map { $0.quantity.doubleValue(for: diastolicUnit) },
            glucoseMGDL: snapshot.latestGlucose.map { $0.quantity.doubleValue(for: glucoseUnit) }
        )
        alertCenter.syncMedicationSlots(medicationStore.todaySlots)
        
        let hour = Calendar.current.component(.hour, from: .now)
        if hour >= 15, snapshot.stepsToday > 0, snapshot.stepsToday < snapshot.stepGoal {
            alertCenter.ingestMovementNudge(steps: snapshot.stepsToday, goal: snapshot.stepGoal)
        }
    }
}
