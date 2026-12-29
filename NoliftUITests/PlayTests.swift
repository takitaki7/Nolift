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

    private func begin(_ app: XCUIApplication) {
        XCTAssertTrue(app.buttons["begin"].waitForExistence(timeout: 20))
        app.buttons["begin"].tap()
        XCTAssertTrue(element(app, "pad").waitForExistence(timeout: 5))
        sleep(1)
    }

    func testDrawAndSend() {
        let app = launch()
        XCTAssertTrue(app.buttons["begin"].waitForExistence(timeout: 20))
        sleep(1)
        photo("0-welcome")
        begin(app)
        photo("1-draw")
        app.buttons["shuffle"].tap()
        let word = app.staticTexts["drawTitle"].label
        drag(app, from: CGVector(dx: 0.2, dy: 0.2), to: CGVector(dx: 0.8, dy: 0.7))
        XCTAssertTrue(app.buttons["send"].waitForExistence(timeout: 5), "指をはなしても終わらない")
        XCTAssertEqual(app.staticTexts["sendTitle"].label, word)
        sleep(2)
        photo("3-send")
        // 描きなおすと、同じお題の新しい紙にもどる
        app.buttons["redo"].tap()
        XCTAssertTrue(app.buttons["send"].waitForNonExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["drawTitle"].label, word)
        drag(app, from: CGVector(dx: 0.8, dy: 0.2), to: CGVector(dx: 0.2, dy: 0.7))
        XCTAssertTrue(app.buttons["send"].waitForExistence(timeout: 5))
        app.buttons["send"].tap()
        XCTAssertTrue(menuItem(app, ["Copy", "コピー"]).waitForExistence(timeout: 60), "共有メニューの中身が出ない")
        sleep(2)
        photo("4-share")
    }

    func testTabsAndSettings() {
        let app = launch()
        begin(app)
        app.tabBars.buttons["これまで"].tap()
        XCTAssertTrue(app.staticTexts["まだ線がないよ"].waitForExistence(timeout: 5))
        photo("e-album-empty")
        app.tabBars.buttons["描く"].tap()
        app.buttons["settings"].tap()
        let field = element(app, "nickname")
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("Rei")
        XCTAssertTrue(element(app, "privacy").exists, "プライバシーへのリンクがない")
        sleep(1)
        photo("f-settings")
        app.buttons["done"].tap()
        app.tabBars.buttons["当てる"].tap()
        XCTAssertTrue(app.buttons["sample0"].waitForExistence(timeout: 5))
        sleep(1)
        photo("g-guess-tab")
        app.buttons["sample0"].tap()
        XCTAssertTrue(app.buttons["tile0"].waitForExistence(timeout: 5))
        app.buttons["close"].tap()
        XCTAssertTrue(app.buttons["tile0"].waitForNonExistence(timeout: 5))
        app.tabBars.buttons["描く"].tap()
        drag(app, from: CGVector(dx: 0.2, dy: 0.2), to: CGVector(dx: 0.8, dy: 0.7))
        XCTAssertTrue(app.buttons["name"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["name"].label.contains("Rei"), "設定した名前が使われない")
    }

    /// 共有メニューの項目（シミュレータの言語によって名前が変わる）
    private func menuItem(_ app: XCUIApplication, _ names: [String]) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label IN %@", names)).firstMatch
    }

    func testSendFilm() {
        let app = launch()
        begin(app)
        drag(app, from: CGVector(dx: 0.2, dy: 0.2), to: CGVector(dx: 0.8, dy: 0.7))
        XCTAssertTrue(app.buttons["more"].waitForExistence(timeout: 5))
        app.buttons["more"].tap()
        XCTAssertTrue(app.buttons["動画にする"].waitForExistence(timeout: 5))
        sleep(1)
        photo("a-film-menu")
        app.buttons["動画にする"].tap()
        let save = menuItem(app, ["Save Video", "ビデオを保存"])
        let shown = save.waitForExistence(timeout: 120)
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
        // 送った線が「これまで」に残る
        app.buttons["close"].tap()
        app.tabBars.buttons["これまで"].tap()
        XCTAssertTrue(element(app, "record").waitForExistence(timeout: 5))
        sleep(1)
        photo("h-album")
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
        XCTAssertTrue(app.staticTexts["drawTitle"].waitForExistence(timeout: 5))
        sleep(1)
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
        app.alerts.buttons["Give up"].tap()
        XCTAssertTrue(app.staticTexts["resultWord"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["resultWord"].label, "UMBRELLA")
        app.buttons["close"].tap()
        XCTAssertTrue(app.tabBars.buttons["Draw"].waitForExistence(timeout: 5))
        sleep(1)
        photo("9-draw-en")
    }
}
