import XCTest

/// 本物の画面を、人と同じ操作だけで遊びきる。各画面の写真も残す。
final class PlayTests: XCTestCase {
    /// 「ゆい」が「かさ」を描いて送ったリンク（Web版で作成）
    private let link = "https://nolift.pages.dev/#s-1f30g02000g23EM3DIV28PZIN1nKcPGBRFY7EPFBbhAag9K350x5W979pA49CTKHA7MzoT5QUzTYvWf1bkcKnXeooXrzytWuv40v43uoIqjvpT8oSDlfRkWdjFqefwd1XbNEYaAWvyVXXUecUP6V3PUohV4oWE4XN8YlrafwdSzezJfUffbxDV"

    override func setUp() { continueAfterFailure = false }

    private func launch(_ language: String = "ja", link: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uitest", "-AppleLanguages", "(\(language))"]
        if let link { app.launchEnvironment["NOLIFT_LINK"] = link }
        app.launch()
        return app
    }

    private func photo(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    private func drag(_ app: XCUIApplication, from: CGVector, to: CGVector) {
        let pad = element(app, "pad")
        XCTAssertTrue(pad.waitForExistence(timeout: 5))
        pad.coordinate(withNormalizedOffset: from)
            .press(forDuration: 0.05, thenDragTo: pad.coordinate(withNormalizedOffset: to), withVelocity: 300, thenHoldForDuration: 0)
    }

    func testDrawAndSend() {
        let app = launch()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 20))
        sleep(3)
        photo("1-home")
        XCTAssertTrue(element(app, "privacy").exists, "プライバシーへのリンクがない")
        app.buttons["start"].tap()
        XCTAssertTrue(app.buttons["word3"].waitForExistence(timeout: 5))
        photo("2-pick")
        app.buttons["word0"].tap()
        drag(app, from: CGVector(dx: 0.2, dy: 0.2), to: CGVector(dx: 0.8, dy: 0.7))
        XCTAssertTrue(app.buttons["send"].waitForExistence(timeout: 5), "指をはなしても終わらない")
        sleep(2)
        photo("3-send")
        app.buttons["send"].tap()
        XCTAssertTrue(menuItem(app, ["Copy", "コピー"]).waitForExistence(timeout: 60), "共有メニューの中身が出ない")
        sleep(2)
        photo("4-share")
    }

    /// 共有メニューの項目（シミュレータの言語によって名前が変わる）
    private func menuItem(_ app: XCUIApplication, _ names: [String]) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label IN %@", names)).firstMatch
    }

    func testSendFilm() {
        let app = launch()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 20))
        app.buttons["start"].tap()
        XCTAssertTrue(app.buttons["word1"].waitForExistence(timeout: 5))
        app.buttons["word1"].tap()
        drag(app, from: CGVector(dx: 0.2, dy: 0.2), to: CGVector(dx: 0.8, dy: 0.7))
        let ready = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true AND label == '動画で送る'"), object: app.buttons["sendFilm"])
        XCTAssertEqual(XCTWaiter().wait(for: [ready], timeout: 90), .completed, "動画ができない")
        photo("a-film-ready")
        app.buttons["sendFilm"].tap()
        let save = menuItem(app, ["Save Video", "ビデオを保存"])
        let shown = save.waitForExistence(timeout: 60)
        sleep(2)
        photo("b-film-share")
        XCTAssertTrue(shown, "共有メニューに「ビデオを保存」が出ない")
        // 写真に保存しても落ちない（許可の説明文がないと、ここで落ちる）
        save.tap()
        let board = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = board.alerts.buttons.matching(NSPredicate(format: "label IN %@", ["Allow", "許可", "OK"])).firstMatch
        if allow.waitForExistence(timeout: 15) {
            photo("c-film-permission")
            allow.tap()
        }
        sleep(3)
        photo("d-film-saved")
        XCTAssertEqual(app.state, .runningForeground, "保存で落ちた")
    }

    func testGuessFriendLineAndDrawBack() {
        let app = launch(link: link)
        XCTAssertTrue(app.staticTexts["from"].waitForExistence(timeout: 20))
        XCTAssertEqual(app.staticTexts["from"].label, "ゆいの線")
        sleep(3)
        photo("5-guess")
        for letter in ["か", "さ"] {
            app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'tile' AND label == %@ AND enabled == true", letter)).firstMatch.tap()
        }
        XCTAssertTrue(app.staticTexts["resultWord"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["resultWord"].label, "かさ")
        XCTAssertTrue(app.staticTexts["resultHead"].label.contains("正解"))
        sleep(2)
        photo("6-result")

        app.buttons["reply"].tap()
        XCTAssertTrue(app.buttons["word1"].waitForExistence(timeout: 5))
        app.buttons["word1"].tap()
        // 前の線の終点から離れた場所では描けない
        drag(app, from: CGVector(dx: 0.1, dy: 0.1), to: CGVector(dx: 0.5, dy: 0.1))
        XCTAssertTrue(app.staticTexts["丸から描きはじめてね"].waitForExistence(timeout: 3))
        photo("7-draw")
        drag(app, from: CGVector(dx: 0.67, dy: 0.78), to: CGVector(dx: 0.2, dy: 0.3))
        XCTAssertTrue(app.buttons["send"].waitForExistence(timeout: 5))
    }

    func testEnglish() {
        let app = launch("en", link: link)
        XCTAssertTrue(app.staticTexts["from"].waitForExistence(timeout: 20))
        sleep(2)
        photo("8-guess-en")
        app.buttons["giveUp"].tap()
        XCTAssertTrue(app.staticTexts["resultWord"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["resultWord"].label, "UMBRELLA")
        app.buttons["home"].tap()
        XCTAssertTrue(app.buttons["start"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.buttons["start"].label, "Draw a line and send it")
        app.swipeUp()
        sleep(1)
        photo("9-home-en")
    }
}
