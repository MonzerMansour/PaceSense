//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import XCTest
import XCTestExtensions


final class SchedulerTests: XCTestCase {
    @MainActor
    override func setUp() async throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--skipOnboarding", "--disableFirebase"]
        app.deleteAndLaunch(withSpringboardAppName: "PaceSense")
    }
    
    
    @MainActor
    func testScheduler() throws {
        let app = XCUIApplication()
        
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 2.0))
        
        sleep(for: .seconds(5))
        
        XCTAssertTrue(app.tabBars["Tab Bar"].buttons["Plan"].exists)
        app.tabBars["Tab Bar"].buttons["Plan"].tap()
        
        XCTAssertTrue(app.buttons["Start Check-In"].waitForExistence(timeout: 5))
        app.buttons["Start Check-In"].tap()
        
        XCTAssertTrue(app.staticTexts["Morning Energy Check-In"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.navigationBars.buttons["Cancel"].exists)
        app.navigationBars.buttons["Cancel"].tap()
    }
}
