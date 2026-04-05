//
//  TaskTideUITests.swift
//  TaskTideUITests
//
//  Created by MACBOOK on 26/03/2026.
//

import XCTest

final class TaskTideUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testInlineAddTaskFlow() throws {
        let app = XCUIApplication()
        app.launch()

        let addButton = app.buttons["addTaskFAB"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 3))
        addButton.tap()

        let field = app.textFields["inlineTaskField"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("UI Test Task")

        let inlineAdd = app.buttons["inlineAddButton"]
        XCTAssertTrue(inlineAdd.waitForExistence(timeout: 2))
        inlineAdd.tap()

        XCTAssertTrue(app.staticTexts["UI Test Task"].waitForExistence(timeout: 3))
    }

    @MainActor
    func testSettingsHasOnlyEssentialOptions() throws {
        let app = XCUIApplication()
        app.launch()

        let settingsButton = app.buttons["settingsButton"]
        XCTAssertTrue(settingsButton.waitForExistence(timeout: 3))
        settingsButton.tap()

        XCTAssertTrue(app.switches["Dark Theme"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Provider"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.staticTexts["First Day"].exists)
    }

    @MainActor
    func testDateStripSwipeUpdatesMonthContext() throws {
        let app = XCUIApplication()
        app.launch()

        let monthTitle = app.staticTexts["monthTitle"]
        XCTAssertTrue(monthTitle.waitForExistence(timeout: 3))
        let initialTitle = monthTitle.label

        let dateStrip = app.scrollViews["dateStrip"]
        XCTAssertTrue(dateStrip.waitForExistence(timeout: 3))

        for _ in 0..<5 {
            dateStrip.swipeLeft()
        }

        XCTAssertNotEqual(monthTitle.label, initialTitle)
    }

    @MainActor
    func testSwipeLeftDeleteRemovesTask() throws {
        let app = XCUIApplication()
        app.launch()

        let addButton = app.buttons["addTaskFAB"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 3))
        addButton.tap()

        let field = app.textFields["inlineTaskField"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Swipe Delete Task")

        let inlineAdd = app.buttons["inlineAddButton"]
        XCTAssertTrue(inlineAdd.waitForExistence(timeout: 2))
        inlineAdd.tap()

        let taskLabel = app.staticTexts["Swipe Delete Task"]
        XCTAssertTrue(taskLabel.waitForExistence(timeout: 3))
        taskLabel.swipeLeft()

        let deleteButton = app.buttons["swipeDeleteButton"]
        XCTAssertTrue(deleteButton.waitForExistence(timeout: 2))
        deleteButton.tap()

        XCTAssertFalse(taskLabel.waitForExistence(timeout: 1))
    }

    @MainActor
    func testLaunchPerformance() throws {
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }
}
