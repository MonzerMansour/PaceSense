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


enum DashboardActivityBuilder {
    static func stepsByDay(from statistics: some Sequence<HKStatistics>) -> [String: Int] {
        var result: [String: Int] = [:]
        for statistic in statistics {
            result[CheckInStore.dayKey(for: statistic.startDate)] =
                Int(statistic.sumQuantity()?.doubleValue(for: .count()) ?? 0)
        }
        return result
    }
    
    
    static func heartRateByDay(from statistics: some Sequence<HKStatistics>) -> [String: Double] {
        var result: [String: Double] = [:]
        for statistic in statistics {
            result[CheckInStore.dayKey(for: statistic.startDate)] =
                statistic.averageQuantity()?.doubleValue(for: SampleType<HKQuantitySample>.heartRate.displayUnit) ?? 0
        }
        return result
    }
    
    
    static func makePoint(
        dayKey: String,
        date: Date,
        stepsByDay: [String: Int],
        heartRateByDay: [String: Double],
        checkIns: [EnergyCheckIn]
    ) -> DayActivityPoint {
        let checkIn = checkIns.first { $0.dayKey == dayKey }
        return DayActivityPoint(
            dayKey: dayKey,
            date: date,
            steps: stepsByDay[dayKey],
            goal: PacingBudget.suggestedStepGoal(checkIn: checkIn),
            budget: PacingBudget.suggestedSteps(checkIn: checkIn),
            averageHeartRate: heartRateByDay[dayKey]
        )
    }
    
    
    static func weekPoints(
        stepsByDay: [String: Int],
        heartRateByDay: [String: Double],
        checkIns: [EnergyCheckIn],
        calendar: Calendar = .current,
        now: Date = .now
    ) -> [DayActivityPoint] {
        let today = calendar.startOfDay(for: now)
        return (0..<7).compactMap { offset -> DayActivityPoint? in
            guard let date = calendar.date(byAdding: .day, value: -6 + offset, to: today) else {
                return nil
            }
            let key = CheckInStore.dayKey(for: date)
            return makePoint(
                dayKey: key,
                date: date,
                stepsByDay: stepsByDay,
                heartRateByDay: heartRateByDay,
                checkIns: checkIns
            )
        }
    }
    
    
    static func allPoints(
        stepsByDay: [String: Int],
        heartRateByDay: [String: Double],
        checkIns: [EnergyCheckIn]
    ) -> [String: DayActivityPoint] {
        let formatter = DateFormatter()
        formatter.calendar = .current
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        
        let keys = Set(stepsByDay.keys).union(heartRateByDay.keys)
        var result: [String: DayActivityPoint] = [:]
        for key in keys {
            guard let date = formatter.date(from: key) else { continue }
            result[key] = makePoint(
                dayKey: key,
                date: date,
                stepsByDay: stepsByDay,
                heartRateByDay: heartRateByDay,
                checkIns: checkIns
            )
        }
        return result
    }
}
