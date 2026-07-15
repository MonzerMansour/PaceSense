//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import XCTest
@testable import PaceSense


final class PaceSenseTests: XCTestCase {
    func testBudgetReducesOnLowEnergyAndPEM() {
        let checkIn = EnergyCheckIn(
            dayKey: "2026-07-14",
            date: .now,
            energyLevel: 2,
            sleepHours: 4.5,
            pemCrash: .yes,
            plannedIntensity: .rest
        )
        let budget = PacingBudget.suggestedSteps(checkIn: checkIn, baselineSteps: 5_000)
        XCTAssertLessThan(budget, 2_000)
        XCTAssertGreaterThanOrEqual(budget, 500)
    }
    
    
    func testBudgetDefaultWithoutCheckIn() {
        XCTAssertEqual(PacingBudget.suggestedSteps(checkIn: nil, baselineSteps: 5_000), 5_000)
        XCTAssertEqual(PacingBudget.suggestedStepGoal(checkIn: nil, baselineSteps: 5_000), 1_000)
    }
    
    
    func testStepGoalScalesWithBudget() {
        let checkIn = EnergyCheckIn(
            dayKey: "2026-07-14",
            date: .now,
            energyLevel: 2,
            sleepHours: 4.5,
            pemCrash: .yes,
            plannedIntensity: .rest
        )
        let budget = PacingBudget.suggestedSteps(checkIn: checkIn, baselineSteps: 5_000)
        let goal = PacingBudget.suggestedStepGoal(checkIn: checkIn, baselineSteps: 5_000)
        XCTAssertLessThan(goal, budget)
        XCTAssertGreaterThanOrEqual(goal, 500)
    }
    
    
    func testSleepHoursDeriveQualityAndDecodeLegacy() throws {
        XCTAssertEqual(EnergyCheckIn.quality(fromHours: 4), .poor)
        XCTAssertEqual(EnergyCheckIn.quality(fromHours: 7.5), .good)
        
        let legacy = """
            {"dayKey":"2026-07-01","date":0,"energyLevel":6,"sleepQuality":"fair","pemCrash":"no","plannedIntensity":"light"}
            """.data(using: .utf8)!
        let decoded = try JSONDecoder().decode(EnergyCheckIn.self, from: legacy)
        XCTAssertEqual(decoded.sleepHours, EnergyCheckIn.defaultHours(for: .fair))
        XCTAssertEqual(decoded.sleepQuality, .fair)
    }
    
    
    func testLearnCatalogGrew() {
        XCTAssertGreaterThanOrEqual(LearnArticle.catalog.count, 10)
        XCTAssertFalse(LearnArticle.articles(tag: "Sleep").isEmpty)
    }
    
    
    func testDayPaceStatusRange() {
        XCTAssertEqual(DayPaceStatus.status(steps: nil, goal: 1_000, budget: 5_000), .noData)
        XCTAssertEqual(DayPaceStatus.status(steps: 500, goal: 1_000, budget: 5_000), .belowGoal)
        XCTAssertEqual(DayPaceStatus.status(steps: 2_500, goal: 1_000, budget: 5_000), .inRange)
        XCTAssertEqual(DayPaceStatus.status(steps: 7_000, goal: 1_000, budget: 5_000), .overBudget)
    }
    
    
    func testVitalsEvaluatorUrgentThresholds() {
        XCTAssertNotNil(HealthVitalsEvaluator.evaluateHeartRate(125))
        XCTAssertNil(HealthVitalsEvaluator.evaluateHeartRate(90))
        XCTAssertNotNil(HealthVitalsEvaluator.evaluateBloodPressure(systolic: 150, diastolic: 80))
        XCTAssertNotNil(HealthVitalsEvaluator.evaluateGlucoseMGDL(200))
        XCTAssertNotNil(HealthVitalsEvaluator.evaluateGlucoseMGDL(60))
        XCTAssertNil(HealthVitalsEvaluator.evaluateGlucoseMGDL(110))
    }
    
    
    func testMedicationNineHourScheduleAdvancesFromLastTaken() {
        let calendar = Calendar(identifier: .gregorian)
        var components = DateComponents()
        components.year = 2026
        components.month = 7
        components.day = 14
        components.hour = 8
        components.minute = 0
        let lastTaken = calendar.date(from: components)!
        
        let med = Medication(
            name: "Example",
            intervalHours: 9,
            preferredHour: 8,
            preferredMinute: 0,
            lastTaken: lastTaken
        )
        let doses = MedicationScheduleEngine.plannedDoses(
            for: med,
            from: lastTaken.addingTimeInterval(60),
            horizonDays: 3,
            calendar: calendar
        )
        XCTAssertFalse(doses.isEmpty)
        // First dose ~9h after last taken, nudged into daytime if needed.
        let first = doses[0].scheduledAt
        XCTAssertGreaterThanOrEqual(first, lastTaken.addingTimeInterval(8 * 3600))
        let hour = calendar.component(.hour, from: first)
        XCTAssertGreaterThanOrEqual(hour, MedicationScheduleEngine.dayStartHour)
        XCTAssertLessThan(hour, MedicationScheduleEngine.dayEndHour)
    }
    
    
    func testCoachPlanParserExtractsJSON() {
        let text = """
            Here is a gentle plan.
            ```json
            {"planEvents":[{"title":"Walk","kind":"exercise","startHour":10,"startMinute":0,"durationMinutes":15,"exerciseType":"walk","notes":null}]}
            ```
            """
        let proposal = CoachPlanParser.parse(from: text)
        XCTAssertEqual(proposal?.planEvents.count, 1)
        XCTAssertEqual(proposal?.planEvents.first?.title, "Walk")
    }
    
    
    func testCoachPlanParserSanitizeRemovesJSON() {
        let text = """
            Here's a practical pacing plan for the rest of your day.
            json {"planEvents":[{"title":"Rest","kind":"rest","startHour":14,"startMinute":0,"durationMinutes":30,"exerciseType":null,"notes":null}]}
            """
        let cleaned = CoachPlanParser.sanitizeForDisplay(text)
        XCTAssertTrue(cleaned.contains("practical pacing plan"))
        XCTAssertFalse(cleaned.contains("planEvents"))
        XCTAssertFalse(cleaned.contains("json {"))
    }
    
    
    func testCoachPlanParserExtractsNarrativeSchedule() {
        let text = """
            Here is a breakdown of your day:
            Afternoon: your Checkup at 12:00 PM and a Walk at 12:33 PM.
            Evening: a second Walk at 6:01 PM.
            """
        let proposal = CoachPlanParser.parse(from: text)
        XCTAssertEqual(proposal?.planEvents.count, 3)
        XCTAssertEqual(proposal?.planEvents.map(\.title), ["Checkup", "Walk", "Walk"])
    }
    
    
    func testCoachPendingPromptCodecRoundTrip() {
        let encoded = CoachPendingPromptCodec.encode(
            display: "Plan my day",
            backend: CoachPrompts.planMyDayBackend
        )
        let decoded = CoachPendingPromptCodec.decode(encoded)
        XCTAssertEqual(decoded.display, "Plan my day")
        XCTAssertEqual(decoded.backend, CoachPrompts.planMyDayBackend)
    }
    
    
    func testMedicationClusteringGroupsNearbyMeds() {
        let calendar = Calendar(identifier: .gregorian)
        let nowComponents = DateComponents(year: 2026, month: 7, day: 14, hour: 7, minute: 0)
        let now = calendar.date(from: nowComponents)!
        
        let a = Medication(name: "A", intervalHours: 24, preferredHour: 9, preferredMinute: 0)
        let b = Medication(name: "B", intervalHours: 24, preferredHour: 9, preferredMinute: 20)
        let slots = MedicationScheduleEngine.clusteredSlots(
            medications: [a, b],
            from: now,
            horizonDays: 1,
            calendar: calendar
        )
        XCTAssertFalse(slots.isEmpty)
        XCTAssertTrue(slots.contains { $0.doses.count >= 2 })
    }
}
