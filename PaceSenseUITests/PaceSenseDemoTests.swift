//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2026 Stanford University
//
// SPDX-License-Identifier: MIT
//

import XCTest
import XCTestExtensions


final class PaceSenseDemoTests: XCTestCase {
    @MainActor
    override func setUp() async throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--skipOnboarding", "--disableFirebase"]
        app.launch()
    }
    
    
    @MainActor
    func testTabsLearnAndCoachSafety() {
        let app = XCUIApplication()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 5))
        
        XCTAssertTrue(app.tabBars["Tab Bar"].buttons["Today"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Energy Bank"].waitForExistence(timeout: 5))
        
        app.tabBars["Tab Bar"].buttons["Learn"].tap()
        XCTAssertTrue(app.staticTexts["What is pacing / PEM?"].waitForExistence(timeout: 3))
        app.staticTexts["What is pacing / PEM?"].tap()
        XCTAssertTrue(app.staticTexts["Stanford Spezi education stub — replace with clinician-reviewed copy"].waitForExistence(timeout: 3))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        
        XCTAssertTrue(app.staticTexts["How to use an energy budget"].exists)
        app.staticTexts["How to use an energy budget"].tap()
        app.navigationBars.buttons.element(boundBy: 0).tap()
        
        XCTAssertTrue(app.staticTexts["How PaceSense uses HealthKit"].exists)
        app.staticTexts["How PaceSense uses HealthKit"].tap()
        app.navigationBars.buttons.element(boundBy: 0).tap()
        
        app.tabBars["Tab Bar"].buttons["Coach"].tap()
        XCTAssertTrue(
            app.staticTexts
                .matching(NSPredicate(format: "label CONTAINS 'pacing only'"))
                .firstMatch
                .waitForExistence(timeout: 5)
        )
        XCTAssertTrue(app.buttons["Add API Key"].waitForExistence(timeout: 5) || app.buttons["API Key"].exists)
    }
}
