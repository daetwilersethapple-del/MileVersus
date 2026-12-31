import XCTest

final class MileVersusUITests: XCTestCase {
    private func launch() -> XCUIApplication {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        #if !DEBUG
        app.launchArguments += ["-developer.samples", "YES"]
        #endif
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Overview"].waitForExistence(timeout: 10))
        return app
    }

    private func openInfo(in app: XCUIApplication) {
        app.tabBars.buttons["Goals"].tap()
        app.buttons["goals.settings"].tap()
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<10 {
            if element.isHittable { return }
            app.scrollViews.firstMatch.swipeUp()
        }
        XCTAssertTrue(element.isHittable)
    }

    func testEnglishHomeAndHealthDisclosureBehindInfo() {
        let app = launch()
        XCTAssertTrue(app.tabBars.buttons["Overview"].exists)
        #if !DEBUG
        XCTAssertFalse(app.staticTexts["Sample data"].firstMatch.exists)
        #endif
        XCTAssertFalse(app.navigationBars.staticTexts["MileVersus"].exists)
        XCTAssertFalse(app.buttons["info.connect"].exists)
        let hero = app.staticTexts["Your year.\nAt your pace."]
        XCTAssertTrue(hero.exists)
        XCTAssertFalse(app.buttons["goals.settings"].exists)
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "English home"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        openInfo(in: app)
        XCTAssertTrue(app.buttons["info.connect"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["About & Health access"].exists)
        #if !DEBUG
        XCTAssertFalse(app.switches["developer.samples"].exists)
        XCTAssertFalse(app.staticTexts["Developer tools"].exists)
        #endif
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["goals.settings"].exists)
    }

    #if DEBUG
    func testSampleInsightsGoalsHistoryAndBothThemes() {
        let app = launch()
        openInfo(in: app)
        let samples = app.switches["developer.samples"]
        reveal(samples, in: app)
        if samples.value as? String != "1" { samples.tap() }
        app.buttons["Done"].tap()
        app.tabBars.buttons["Overview"].tap()
        XCTAssertTrue(app.images["overview.samples"].waitForExistence(timeout: 5))

        app.tabBars.buttons["Goals"].tap()
        app.buttons["Kilometers"].tap()
        app.buttons["Annual"].tap()
        let amount = app.textFields["goals.amount"]
        amount.tap()
        amount.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 30) + "500")
        app.buttons["goals.save"].tap()
        XCTAssertTrue(app.staticTexts["Goal saved"].waitForExistence(timeout: 5))
        openInfo(in: app)
        let light = app.segmentedControls["appearance.theme"].buttons["Light"]
        reveal(light, in: app)
        light.tap()
        XCTAssertTrue(light.isSelected)
        let lightScreenshot = XCTAttachment(screenshot: app.screenshot())
        lightScreenshot.name = "Light theme"
        lightScreenshot.lifetime = .keepAlways
        add(lightScreenshot)
        let dark = app.segmentedControls["appearance.theme"].buttons["Dark"]
        dark.tap()
        XCTAssertTrue(dark.isSelected)
        let darkScreenshot = XCTAttachment(screenshot: app.screenshot())
        darkScreenshot.name = "Dark theme"
        darkScreenshot.lifetime = .keepAlways
        add(darkScreenshot)
        app.segmentedControls["appearance.theme"].buttons["System"].tap()
        app.buttons["Done"].tap()

        app.tabBars.buttons["History"].tap()
        reveal(app.staticTexts["Your year in motion"], in: app)
        XCTAssertTrue(app.staticTexts["Your year in motion"].waitForExistence(timeout: 5))
        let heatmap = XCTAttachment(screenshot: app.screenshot())
        heatmap.name = "Annual sample heatmap"
        heatmap.lifetime = .keepAlways
        add(heatmap)
        app.tabBars.buttons["Overview"].tap()
        XCTAssertTrue(app.staticTexts["Mileage bank"].firstMatch.waitForExistence(timeout: 5))
        let overview = XCTAttachment(screenshot: app.screenshot())
        overview.name = "Sample overview"
        overview.lifetime = .keepAlways
        add(overview)

        openInfo(in: app)
        reveal(samples, in: app)
        if samples.value as? String == "1" { samples.tap() }
        app.buttons["Done"].tap()
    }
    #endif
}
