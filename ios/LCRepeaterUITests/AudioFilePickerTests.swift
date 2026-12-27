import XCTest

final class AudioFilePickerTests: XCTestCase {
    @MainActor
    func testMP3SelectionClosesPickerAndDecodesAudio() throws {
        let app = XCUIApplication()
        let args = ["--smoke-audio-picker", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        #if targetEnvironment(simulator)
        // Register a fresh file with the simulator’s Files provider. A direct write
        // into the app sandbox can leave the document picker showing an empty folder.
        app.launchArguments = args + ["--prepare-picker-file"]
        app.launch()
        let save = app.buttons.matching(NSPredicate(format: "label IN %@", ["Save", "저장"])).firstMatch
        guard save.waitForExistence(timeout: 60) else {
            XCTFail("Exporter not shown: \(app.debugDescription)")
            return
        }
        // Import shows the device root. Confirm we really left the app's own
        // folder before saving: the Save button stays visible during navigation.
        let container = app.cells.matching(NSPredicate(
            format: "label BEGINSWITH %@", "Repeat Player")).firstMatch
        if !container.waitForExistence(timeout: 4) {
            let parent = app.buttons.matching(NSPredicate(
                format: "label IN %@ OR identifier == 'BackButton' OR identifier == 'DOC.navBarButton.backInHistory'",
                ["On My iPhone", "나의 iPhone", "On My iPad", "나의 iPad", "Back", "뒤로"])).firstMatch
            guard parent.waitForExistence(timeout: 12), parent.isHittable else {
                XCTFail("Cannot navigate to the local Files directory: \(app.debugDescription)")
                return
            }
            parent.tap()
        }
        guard container.waitForExistence(timeout: 30) else {
            XCTFail("Local Files directory not loaded: \(app.debugDescription)")
            return
        }
        let usable = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "isEnabled == true AND isHittable == true"),
            object: save
        )
        guard XCTWaiter.wait(for: [usable], timeout: 20) == .completed else {
            XCTFail("File export unavailable: \(app.debugDescription)")
            return
        }
        save.tap()
        let ready = app.staticTexts["picker-smoke.result"]
        let prefix = "MP3 준비 완료: "
        let seeded = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label BEGINSWITH %@", prefix), object: ready)
        guard XCTWaiter.wait(for: [seeded], timeout: 20) == .completed else {
            XCTFail("MP3 준비 실패: \(app.debugDescription)")
            return
        }
        let name = String(ready.label.dropFirst(prefix.count))
        XCTAssertTrue(name.hasPrefix("토익 회귀 "))
        #else
        let name = "토익 회귀"
        app.launchArguments = args
        app.launch()
        #endif
        app.buttons["picker-smoke.open"].tap()
        let file = app.cells.matching(NSPredicate(format: "label CONTAINS %@", name)).firstMatch
        guard file.waitForExistence(timeout: 20) else {
            XCTFail("MP3 not listed: \(app.debugDescription)")
            return
        }
        XCTAssertTrue(file.isEnabled)
        // Tap the file icon; the middle of an icon-mode cell is its filename.
        file.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)).tap()
        // Some OS versions require Open after selecting a file, others import immediately.
        let open = app.buttons.matching(NSPredicate(format: "label IN %@", ["Open", "열기"])).firstMatch
        if open.waitForExistence(timeout: 2), open.isHittable { open.tap() }
        let imported = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "가져오기 확인:")).firstMatch
        XCTAssertTrue(imported.waitForExistence(timeout: 20), app.debugDescription)
        XCTAssertTrue(imported.label.contains(name))
        XCTAssertTrue(app.buttons["picker-smoke.open"].isHittable)
    }

    @MainActor
    func testCancelReturnsWithoutStartingConversion() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--smoke-audio-picker", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        app.buttons["picker-smoke.open"].tap()
        let cancel = app.buttons.matching(NSPredicate(format: "label IN %@", ["Cancel", "취소"])).firstMatch
        // A new simulator may still be starting the out-of-process Files UI.
        guard cancel.waitForExistence(timeout: 60) else {
            XCTFail("Cancel unavailable: \(app.debugDescription)")
            return
        }
        cancel.tap()
        XCTAssertTrue(app.buttons["picker-smoke.open"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.staticTexts["picker-smoke.result"].label, "선택 전")
    }
}

// MARK: - iPhone Duo: PlayerView 720pt layout boundary
//
// Kept in this file because it is the only source in the LCRepeaterUITests target
// (adding a file means regenerating the project with scripts/generate_ios_project.py).
//
// Precondition: `contract.lrlesson` (python3 tests/make_fixture.py) is in the app's
// Documents folder, as in .github/workflows/ios.yml. `--smoke-test` imports it and opens
// it in PlayerView. Run on a simulator where rotating moves PlayerView across 720pt
// (an iPad); most iPhones never reach 720pt and fail the precondition check instead.
final class PlayerLayoutStateTests: XCTestCase {
    private enum Layout: String {
        case sideBySide = "두 열(HStack)"
        case stacked = "한 열(VStack)"
    }

    private enum Crossing { case rotation, sidebar }

    /// Folding/unfolding iPhone Duo moves PlayerView across its 720pt two-column threshold.
    /// What the learner revealed (English or the Korean translation) must survive that.
    @MainActor
    func testSentenceCardFaceSurvivesCrossing720ptLayoutBoundary() throws {
        let app = launchPlayer()
        let crossing = establishCrossing(app)
        let card = sentenceCard(app)

        sentenceCardButton(app).tap()
        XCTAssertTrue(waitUntil(3) { card.label.hasPrefix("영어 문장") },
                      "전제 조건 실패: 카드를 탭해도 영어가 공개되지 않았습니다. 실제: '\(card.label)'")
        crossRepeatedly(app, crossing, times: 10, expectingPrefix: "영어 문장", state: "영어 공개")

        sentenceCardButton(app).tap()
        XCTAssertTrue(waitUntil(3) { card.label.hasPrefix("한국어 문장") },
                      "전제 조건 실패: 카드를 다시 탭해도 한국어 번역이 보이지 않았습니다. 실제: '\(card.label)'")
        crossRepeatedly(app, crossing, times: 2, expectingPrefix: "한국어 문장", state: "한국어 번역")
    }

    /// Guard (passes today): keeping the face across layouts must not keep it across sentences.
    @MainActor
    func testChangingSelectedSentenceStillHidesSourceText() throws {
        let app = launchPlayer()
        // The fixture has a direction (1) and a content sentence (2); show both so there is
        // another sentence to move to. Restored at the end because settings persist.
        let skipDirections = app.switches["시험 안내 문장 건너뛰기"]
        XCTAssertTrue(skipDirections.waitForExistence(timeout: 5), app.debugDescription)
        let wasSkipping = switchIsOn(skipDirections)
        if wasSkipping { flip(skipDirections) }
        let previous = app.buttons["이전 문장"]
        XCTAssertTrue(waitUntil(5) { previous.exists && previous.isEnabled },
                      "전제 조건 실패: 이동할 이전 문장이 없습니다. \(app.debugDescription)")

        let card = sentenceCard(app)
        sentenceCardButton(app).tap()
        XCTAssertTrue(waitUntil(3) { card.label.hasPrefix("영어 문장") }, "실제: '\(card.label)'")
        previous.tap()
        XCTAssertTrue(waitUntil(3) { card.label.hasPrefix("영어가 가려진 문장") },
                      "선택 문장이 바뀌었는데 SentenceCard가 다시 가려지지 않았습니다. 실제: '\(card.label)'")

        if wasSkipping, switchIsOn(skipDirections) == false { flip(skipDirections) }
    }

    /// Guard (passes today): an open trim sheet keeps its edited range and target sentence.
    @MainActor
    func testTrimSheetKeepsEditedRangeAcrossLayoutBoundary() throws {
        let app = launchPlayer()
        let crossing = establishCrossing(app)
        try XCTSkipIf(crossing != .rotation, "시트가 열린 동안은 회전으로만 경계를 넘길 수 있습니다.")

        app.buttons["구간 조절"].tap()
        XCTAssertTrue(app.navigationBars["구간 조절"].waitForExistence(timeout: 5), app.debugDescription)
        XCTAssertTrue(app.staticTexts["Hello, world."].waitForExistence(timeout: 5),
                      "전제 조건 실패: 트림 시트가 fixture 문장 2를 대상으로 열리지 않았습니다.")

        let stepper = app.steppers.element(boundBy: 0)
        XCTAssertTrue(stepper.waitForExistence(timeout: 5), app.debugDescription)
        let original = trimStartText(app)
        stepper.buttons.element(boundBy: 1).tap()
        if trimStartText(app) == original { stepper.buttons.element(boundBy: 0).tap() }
        let edited = trimStartText(app)
        XCTAssertNotEqual(edited, original, "전제 조건 실패: 시작 값을 바꾸지 못했습니다.")

        for round in 1...2 {
            // The sheet hides PlayerView, so the crossing itself was verified by establishCrossing.
            perform(crossing, app)
            RunLoop.current.run(until: Date().addingTimeInterval(1.5))
            XCTAssertTrue(app.navigationBars["구간 조절"].exists, "레이아웃 전환 \(round)회차에 트림 시트가 닫혔습니다.")
            XCTAssertTrue(app.staticTexts["Hello, world."].exists, "레이아웃 전환 \(round)회차에 트림 대상 문장이 바뀌었습니다.")
            XCTAssertEqual(trimStartText(app), edited, "레이아웃 전환 \(round)회차에 트림 시작 값이 초기화되었습니다.")
        }
        app.navigationBars["구간 조절"].buttons["취소"].tap()
    }

    @MainActor
    func testSavedLessonOpensLibraryOnRelaunch() {
        let app = launchPlayer()
        app.terminate()
        app.launchArguments = []
        app.launch()
        let row = app.descendants(matching: .any).matching(
            NSPredicate(format: "label CONTAINS %@", "오프라인")
        ).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["어디에서 시작할까요?"].exists)
    }

    // MARK: Helpers

    @MainActor
    private func launchPlayer() -> XCUIApplication {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchArguments = ["--smoke-test", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        XCTAssertTrue(sentenceCard(app).waitForExistence(timeout: 30),
                      "전제 조건 실패: PlayerView의 SentenceCard가 없습니다. 앱 Documents에 contract.lrlesson이 있는지 확인하세요. \(app.debugDescription)")
        XCTAssertTrue(sentenceCard(app).label.hasPrefix("영어가 가려진 문장"),
                      "전제 조건 실패: 새 문장 카드가 가려진 상태로 시작하지 않았습니다. 실제: '\(sentenceCard(app).label)'")
        return app
    }

    /// The card's state element (an `Other` in the AX tree, so any type is accepted). Its label
    /// is the face: "영어가 가려진 문장. …", "영어 문장. …" or "한국어 문장. …". Used for reading
    /// state and measuring layout only; taps go to `sentenceCardButton`.
    @MainActor
    private func sentenceCard(_ app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "문장. 탭하면")).firstMatch
    }

    /// The real button inside the card (label like "1 / 1, EN, Hello, world., 탭하면 영어 공개").
    @MainActor
    private func sentenceCardButton(_ app: XCUIApplication) -> XCUIElement {
        let button = sentenceCard(app).buttons.firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 5),
                      "전제 조건 실패: SentenceCard 안에 누를 버튼이 없습니다. \(app.debugDescription)")
        return button
    }

    /// Two columns put the practice settings to the right of the card; one column puts them below.
    @MainActor
    private func layout(_ app: XCUIApplication) -> Layout? {
        let card = sentenceCard(app)
        let practice = app.switches["다 들으면 다음 문장으로"]
        guard card.exists, practice.exists else { return nil }
        let c = card.frame, p = practice.frame
        if p.minX >= c.maxX - 1 { return .sideBySide }
        if p.minY >= c.maxY - 1 { return .stacked }
        return nil
    }

    @MainActor
    private func currentLayout(_ app: XCUIApplication) -> Layout {
        var found: Layout?
        _ = waitUntil(5) { found = self.layout(app); return found != nil }
        guard let found else {
            XCTFail("PlayerView 배치를 판별하지 못했습니다. \(app.debugDescription)")
            return .stacked
        }
        return found
    }

    @MainActor
    private func perform(_ crossing: Crossing, _ app: XCUIApplication) {
        switch crossing {
        case .rotation:
            XCUIDevice.shared.orientation = XCUIDevice.shared.orientation.isLandscape ? .portrait : .landscapeLeft
        case .sidebar:
            let toggle = app.buttons.matching(NSPredicate(
                format: "identifier == 'ToggleSidebar' OR label IN %@",
                ["Show Sidebar", "Hide Sidebar", "사이드바 보기", "사이드바 가리기"])).firstMatch
            if toggle.exists && toggle.isHittable { toggle.tap() }
        }
    }

    /// Finds an action that moves PlayerView across 720pt on this simulator, leaving it crossed once.
    @MainActor
    private func establishCrossing(_ app: XCUIApplication) -> Crossing {
        let start = currentLayout(app)
        for crossing in [Crossing.rotation, .sidebar] {
            perform(crossing, app)
            if waitUntil(5, { self.layout(app).map { $0 != start } ?? false }) { return crossing }
            perform(crossing, app)
            _ = waitUntil(5) { self.layout(app) == start }
        }
        XCTFail("전제 조건 실패: 회전·사이드바 전환으로 PlayerView가 720pt 경계를 넘지 않습니다(항상 \(start.rawValue)). iPad 시뮬레이터에서 실행하세요.")
        return .rotation
    }

    @MainActor
    private func crossRepeatedly(_ app: XCUIApplication, _ crossing: Crossing, times: Int,
                                 expectingPrefix prefix: String, state: String) {
        let card = sentenceCard(app)
        for round in 1...times {
            let before = currentLayout(app)
            perform(crossing, app)
            XCTAssertTrue(waitUntil(5) { self.layout(app).map { $0 != before } ?? false },
                          "전제 조건 실패: \(round)/\(times)회차 전환에서 \(before.rawValue) 배치가 바뀌지 않았습니다.")
            let after = currentLayout(app)
            XCTAssertTrue(waitUntil(1.5) { card.label.hasPrefix(prefix) },
                          "SentenceCard \(state) 상태가 720pt 레이아웃 전환(\(before.rawValue) → \(after.rawValue), \(round)/\(times)회차)에서 초기화됨. 기대 접두어: '\(prefix)', 실제: '\(card.label)'")
        }
    }

    @MainActor
    private func switchIsOn(_ element: XCUIElement) -> Bool {
        (element.value as? String) == "1"
    }

    @MainActor
    private func flip(_ element: XCUIElement) {
        let wasOn = switchIsOn(element)
        // Tap the switch itself at the trailing edge of the row.
        element.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        XCTAssertTrue(waitUntil(3) { self.switchIsOn(element) != wasOn }, "토글을 바꾸지 못했습니다: \(element.label)")
    }

    @MainActor
    private func trimStartText(_ app: XCUIApplication) -> String {
        let text = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "시작 0:")).firstMatch
        return text.exists ? text.label : app.steppers.element(boundBy: 0).label
    }

    @MainActor
    private func waitUntil(_ timeout: TimeInterval, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if condition() { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        return condition()
    }
}
