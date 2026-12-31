import XCTest

final class PlayTests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    private func launch(_ extra: [String] = [], language: String = "ja") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uitest", "-AppleLanguages", "(\(language))", "-AppleLocale", language] + extra
        app.launch()
        XCTAssertTrue(app.otherElements["pad"].waitForExistence(timeout: 60))
        sleep(2)
        return app
    }
    private func photo(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
    private func hold(_ app: XCUIApplication, _ seconds: Double) {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.82)).press(forDuration: seconds)
    }

    /// 指を置く→はなす→もう1回→クリア→次のステージ
    func testPlayAndClear() {
        let app = launch(["-autopilot"])
        photo("1-title")
        hold(app, 0.8)
        XCTAssertTrue(app.staticTexts["why"].waitForExistence(timeout: 5), "はなしてもミスにならない")
        XCTAssertEqual(app.staticTexts["why"].label, "指がはなれた！")
        sleep(1)
        photo("2-miss")
        hold(app, 24)
        XCTAssertTrue(app.staticTexts["clear"].waitForExistence(timeout: 5), "クリアできない")
        sleep(1)
        photo("4-clear")
        app.buttons["stages"].tap()
        XCTAssertTrue(app.buttons["stage2"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["stage2"].isEnabled)
        XCTAssertFalse(app.buttons["stage3"].isEnabled, "まだ遊べないステージが選べる")
        app.buttons["stage1"].tap()
        XCTAssertTrue(app.staticTexts["stage"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["stage"].label, "ステージ 1")
    }

    func testPlayingLooks() {
        let app = launch(["-autopilot"])
        let done = expectation(description: "写真")
        DispatchQueue.global().asyncAfter(deadline: .now() + 6) {
            let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            shot.name = "3-play"
            shot.lifetime = .keepAlways
            DispatchQueue.main.async {
                self.add(shot)
                done.fulfill()
            }
        }
        hold(app, 9)
        wait(for: [done], timeout: 20)
    }

    func testSettings() {
        let app = launch()
        app.buttons["settings"].tap()
        XCTAssertTrue(app.switches["sound"].waitForExistence(timeout: 5))
        sleep(1)
        photo("5-settings")
        app.buttons["language"].tap()
        XCTAssertTrue(app.buttons["한국어"].waitForExistence(timeout: 5))
        app.buttons["한국어"].tap()
        XCTAssertTrue(app.navigationBars["설정"].waitForExistence(timeout: 5), "言語が変わらない")
        app.swipeUp()
        sleep(1)
        photo("6-settings-ko")
        XCTAssertTrue(app.descendants(matching: .any)["privacy"].firstMatch.exists)
        app.buttons["reset"].tap()
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 5), "確認なしで消える")
        app.alerts.buttons["취소"].tap()
        app.buttons["close"].tap()
        XCTAssertEqual(app.staticTexts["rule"].label, "손가락을 떼면 끝.")
    }

    /// 最後のステージをクリアすると、全クリアの画面が出る
    func testFinale() {
        let app = launch(["-autopilot", "-last"], language: "en")
        XCTAssertEqual(app.staticTexts["stage"].label, "Stage 50")
        app.buttons["stages"].tap()
        sleep(2)
        photo("7-stages")
        app.buttons["close"].tap()
        sleep(1)
        photo("8-title-en")
        hold(app, 75)
        XCTAssertTrue(app.staticTexts["finale"].waitForExistence(timeout: 8), "全クリアが出ない")
        sleep(1)
        photo("9-finale")
        app.buttons["finaleClose"].tap()
        XCTAssertTrue(app.staticTexts["stage"].waitForExistence(timeout: 5))
    }
}
