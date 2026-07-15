//
// This source file is part of the PaceSense based on the Stanford Spezi Template Application project
//
// SPDX-FileCopyrightText: 2023 Stanford University
//
// SPDX-License-Identifier: MIT
//

import XCTest
import XCTestExtensions


final class ContactsTests: XCTestCase {
    @MainActor
    override func setUp() async throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["--skipOnboarding", "--disableFirebase"]
        app.launch()
    }
    
    
    @MainActor
    func testContacts() {
        let app = XCUIApplication()
        
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 2.0))
        sleep(for: .seconds(3))
        
        XCTAssertTrue(app.tabBars["Tab Bar"].buttons["Today"].waitForExistence(timeout: 2))
        app.tabBars["Tab Bar"].buttons["Today"].tap()
        
        XCTAssertTrue(app.buttons["Care contacts"].waitForExistence(timeout: 2))
        app.buttons["Care contacts"].tap()
        
        XCTAssertTrue(app.navigationBars["Care Contacts"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.staticTexts["Clinician / care team"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["Set up contact"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.navigationBars["Care Contacts"].buttons["Add Contact"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["Share weekly summary…"].waitForExistence(timeout: 2))
    }
}
