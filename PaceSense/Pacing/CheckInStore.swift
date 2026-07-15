//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import Foundation
import class ModelsR4.QuestionnaireResponse
import Observation
import Spezi


/// Local persistence for energy check-ins (works with `--disableFirebase`).
@Observable
final class CheckInStore: Module, DefaultInitializable, EnvironmentAccessible {
    private static let storageKey = "pacesense.checkins"
    private static let eveningStorageKey = "pacesense.eveningCheckins"
    
    @MainActor private(set) var checkIns: [EnergyCheckIn] = []
    @MainActor private(set) var eveningCheckIns: [EveningCheckIn] = []
    
    
    init() {}
    
    
    @MainActor
    var todaysCheckIn: EnergyCheckIn? {
        checkIns.first { $0.dayKey == Self.dayKey(for: .now) }
    }
    
    @MainActor
    var todaysEveningCheckIn: EveningCheckIn? {
        eveningCheckIns.first { $0.dayKey == Self.dayKey(for: .now) }
    }
    
    /// Prefer today’s morning answers; otherwise yesterday’s (used for today’s budget).
    @MainActor
    var budgetSourceCheckIn: EnergyCheckIn? {
        if let today = todaysCheckIn {
            return today
        }
        let yesterdayKey = Self.dayKey(
            for: Calendar.current.date(byAdding: .day, value: -1, to: .now) ?? .now
        )
        if let yesterdayEvening = eveningCheckIns.first(where: { $0.dayKey == yesterdayKey }) {
            // Synthetic morning seed from last night’s “tomorrow intent”.
            return EnergyCheckIn(
                dayKey: Self.dayKey(for: .now),
                date: .now,
                energyLevel: yesterdayEvening.energyLevel,
                sleepHours: 7,
                pemCrash: yesterdayEvening.pemCrash,
                plannedIntensity: yesterdayEvening.tomorrowIntent
            )
        }
        return checkIns.first { $0.dayKey == yesterdayKey }
    }
    
    @MainActor
    var energyByDayLast7: [String: Int] {
        Dictionary(uniqueKeysWithValues: recent(days: 7).map { ($0.dayKey, $0.energyLevel) })
    }
    
    
    func configure() {
        _Concurrency.Task { @MainActor in
            load()
        }
    }
    
    
    @MainActor
    func record(response: QuestionnaireResponse, on date: Date = .now) {
        guard let checkIn = Self.parse(response: response, on: date) else {
            return
        }
        upsert(checkIn)
    }
    
    
    @MainActor
    func upsert(_ checkIn: EnergyCheckIn) {
        checkIns.removeAll { $0.dayKey == checkIn.dayKey }
        checkIns.append(checkIn)
        checkIns.sort { $0.date > $1.date }
        if checkIns.count > 60 {
            checkIns = Array(checkIns.prefix(60))
        }
        save()
    }
    
    
    @MainActor
    func upsertEvening(_ checkIn: EveningCheckIn) {
        eveningCheckIns.removeAll { $0.dayKey == checkIn.dayKey }
        eveningCheckIns.append(checkIn)
        eveningCheckIns.sort { $0.date > $1.date }
        if eveningCheckIns.count > 60 {
            eveningCheckIns = Array(eveningCheckIns.prefix(60))
        }
        saveEvenings()
    }
    
    
    @MainActor
    func recent(days: Int) -> [EnergyCheckIn] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: .now) ?? .now
        return checkIns.filter { $0.date >= cutoff }
    }
    
    
    @MainActor
    func coachContextSummary(stepsToday: Int, stepGoal: Int, stepBudget: Int) -> String {
        var lines: [String] = []
        lines.append("Today's steps: \(stepsToday)")
        lines.append("Today's step goal (minimum): \(stepGoal)")
        lines.append("Today's step ceiling: \(stepBudget)")
        if stepsToday < stepGoal {
            lines.append("Range status: BELOW GOAL — \(stepGoal - stepsToday) steps to minimum")
        } else if stepsToday > stepBudget {
            lines.append("Range status: OVER CEILING — \(stepsToday - stepBudget) steps past ceiling")
        } else {
            lines.append("Range status: IN RANGE")
        }
        if let today = todaysCheckIn {
            lines.append("Today's morning check-in: \(today.summaryLine)")
        } else {
            lines.append("Today's morning check-in: not completed yet")
        }
        if let evening = todaysEveningCheckIn {
            lines.append("Today's evening check-in: \(evening.summaryLine)")
        } else {
            lines.append("Today's evening check-in: not completed yet")
        }
        let last3 = recent(days: 3)
        if last3.isEmpty {
            lines.append("Last 3 days (morning): no check-ins yet")
        } else {
            lines.append("Last 3 days (morning): " + last3.map(\.summaryLine).joined(separator: " | "))
        }
        return lines.joined(separator: "\n")
    }
    
    
    @MainActor
    private func load() {
        if let data = UserDefaults.standard.data(forKey: Self.storageKey),
           let decoded = try? JSONDecoder().decode([EnergyCheckIn].self, from: data) {
            checkIns = decoded.sorted { $0.date > $1.date }
        } else {
            checkIns = []
        }
        if let data = UserDefaults.standard.data(forKey: Self.eveningStorageKey),
           let decoded = try? JSONDecoder().decode([EveningCheckIn].self, from: data) {
            eveningCheckIns = decoded.sorted { $0.date > $1.date }
        } else {
            eveningCheckIns = []
        }
    }
    
    
    @MainActor
    private func save() {
        guard let data = try? JSONEncoder().encode(checkIns) else {
            return
        }
        UserDefaults.standard.set(data, forKey: Self.storageKey)
    }
    
    
    @MainActor
    private func saveEvenings() {
        guard let data = try? JSONEncoder().encode(eveningCheckIns) else {
            return
        }
        UserDefaults.standard.set(data, forKey: Self.eveningStorageKey)
    }
    
    
    static func dayKey(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = .current
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
    
    
    static func parse(response: QuestionnaireResponse, on date: Date) -> EnergyCheckIn? {
        var energy: Int?
        var sleepQuality: EnergyCheckIn.SleepQuality?
        var pem: EnergyCheckIn.PEMCrash?
        var intensity: EnergyCheckIn.PlannedIntensity?
        
        for item in response.item ?? [] {
            let linkId = item.linkId.value?.string
            guard let answer = item.answer?.first,
                  case let .coding(coding) = answer.value,
                  let code = coding.code?.value?.string else {
                continue
            }
            
            switch linkId {
            case "energy_level":
                energy = Int(code)
            case "sleep_quality":
                sleepQuality = EnergyCheckIn.SleepQuality(rawValue: code)
            case "pem_crash":
                pem = EnergyCheckIn.PEMCrash(rawValue: code)
            case "planned_intensity":
                intensity = EnergyCheckIn.PlannedIntensity(rawValue: code)
            default:
                break
            }
        }
        
        guard let energy, let sleepQuality, let pem, let intensity else {
            return nil
        }
        
        return EnergyCheckIn(
            dayKey: dayKey(for: date),
            date: date,
            energyLevel: energy,
            sleepHours: EnergyCheckIn.defaultHours(for: sleepQuality),
            pemCrash: pem,
            plannedIntensity: intensity
        )
    }
}
