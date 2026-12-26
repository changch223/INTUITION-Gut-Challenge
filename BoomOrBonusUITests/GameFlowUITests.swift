//
//  GameFlowUITests.swift
//  BoomOrBonusUITests
//
//  Drives the main screen, shop, difficulty sheet and result sheet with the Debug launch hook
//  `-seed 20261116` (also suppresses the AppOpenAd) and `-noAds`. `-seed` uses save-qa.json (wiped at launch),
//  never the real save; `-qaSave` relaunches from that file. `-today 20261116` fixes the date so the daily
//  challenge does not depend on the clock. Extra hooks (`-stage`, `-shop`, `-daily`, ...)
//  are listed in Game/DebugHooks.swift.
//

import XCTest

final class GameFlowUITests: XCTestCase {

    private var lostTaps = 0

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func launch(seed: String = "20261116", extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = LocaleArgs.zhHant + ["-seed", seed, "-noAds", "-today", "20261116"] + extra
        app.launch()
        return app
    }

    private func danger(of label: String) -> Int {
        // "加 7 分，危險度 2 格，落空機率 25%"; fog cards carry no number.
        guard let r = label.range(of: "危險度 ") else { return 0 }
        return Int(label[r.upperBound...].prefix(while: { $0.isNumber })) ?? 0
    }

    private func isResultLabel(_ l: String) -> Bool {
        ["安全", "落空", "保命符擋下", "勾銷成功"].contains { l.hasPrefix($0) }
    }

    /// Taps a card and waits until the next pair is dealt, or a panel shows up.
    /// Returns false when a panel (fail / stage clear / result) is showing.
    private func pick(_ app: XCUIApplication, _ i: Int) -> Bool {
        let cards = [app.buttons["card.0"], app.buttons["card.1"]]
        let before = cards.map { $0.label }
        cards[i].tap()
        var retried = false
        let started = Date()
        let deadline = started.addingTimeInterval(8)
        while Date() < deadline {
            if app.buttons["fail.end"].exists || app.buttons["shop.next"].exists
                || app.buttons["result.retry"].exists { return false }
            let now = cards.map { $0.label }
            if now != before, !now.contains(where: isResultLabel) { return true }
            if !retried, Date().timeIntervalSince(started) > 3 {
                // Record (not hide) a swallowed tap, then retry once.
                retried = true
                lostTaps += 1
                print("LOST TAP on card.\(i) hittable=\(cards[i].isHittable) frame=\(cards[i].frame) labels=\(now)")
                cards[i].tap()
            }
            usleep(100_000)
        }
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.lifetime = .keepAlways
        add(shot)
        XCTFail("pick did not resolve within 8s: before=\(before) now=\(cards.map { $0.label }) picks=\(app.descendants(matching: .any)["picks"].label) score=\(app.staticTexts["score"].label)")
        return false
    }

    /// Phase 7a: the app plays its synthesized sounds (feedback is on in UI tests). A pick takes about
    /// (danger + 1) * 115 ms + 140 ms + 800 ms; the old AVAudioPlayer-on-main-thread stall made it 15 s.
    func testPickFlowStaysSmoothWithSoundOn() throws {
        let app = launch(extra: ["-picks", "9", "-shield", "0"])
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 10))
        var times: [TimeInterval] = []
        for _ in 0..<5 {
            let t0 = Date()
            guard pick(app, 0) else { break }
            times.append(Date().timeIntervalSince(t0))
        }
        print("PICK TIMES \(times.map { String(format: "%.2f", $0) })")
        XCTAssertGreaterThanOrEqual(times.count, 3)
        XCTAssertLessThan(times.max() ?? 0, 3.0, "one pick stalled: \(times)")
        XCTAssertLessThan(times.reduce(0, +) / Double(max(times.count, 1)), 2.0, "\(times)")
    }

    func testFailSheetShowsBothButtonsHittable() throws {
        let app = launch()
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.buttons.matching(identifier: "card.0").count, 1, "one element per card")

        // Always take the higher-danger card until picks run out below target.
        var guardCount = 0
        while !app.buttons["fail.end"].exists, guardCount < 120 {
            guardCount += 1
            if app.buttons["shop.next"].exists {
                app.buttons["shop.next"].tap()
                continue
            }
            if app.buttons["result.retry"].exists { break }
            let d0 = danger(of: app.buttons["card.0"].label)
            let d1 = danger(of: app.buttons["card.1"].label)
            _ = pick(app, d1 > d0 ? 1 : 0)
            _ = app.buttons["fail.end"].waitForExistence(timeout: 0.3)
        }
        XCTAssertTrue(app.buttons["fail.end"].waitForExistence(timeout: 5), "reached the fail sheet")
        XCTAssertTrue(app.buttons["fail.ad"].exists)
        // The panel may still be sliding in: wait for hittable instead of reading it right after it exists.
        XCTAssertTrue(waitHittable(app.buttons["fail.end"]))
        XCTAssertTrue(waitHittable(app.buttons["fail.ad"]))
        let end = app.buttons["fail.end"].frame, ad = app.buttons["fail.ad"].frame
        XCTAssertGreaterThan(end.width, 100)
        XCTAssertEqual(end.width, ad.width, accuracy: 2, "equal width")
        XCTAssertLessThanOrEqual(lostTaps, 1)
        // Note: XCUI still lists elements marked accessibilityHidden, so VoiceOver hiding (accessibilityHidden + isModal)
        // cannot be asserted here.
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "fail-sheet"
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// Number of pixels close to the peek tag colors (green 安全 / red 會落空) in the top quarter of a card.
    private func tagPixels(_ card: XCUIElement) -> Int {
        guard let cg = card.screenshot().image.cgImage else { return -1 }
        let w = cg.width, h = cg.height / 4
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                  space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let top = cg.cropping(to: CGRect(x: 0, y: 0, width: w, height: h)) else { return -1 }
        ctx.draw(top, in: CGRect(x: 0, y: 0, width: w, height: h))
        guard let data = ctx.data?.assumingMemoryBound(to: UInt8.self) else { return -1 }
        let colors: [(Int, Int, Int)] = [(0x0F, 0xA5, 0x7C), (0xF0, 0x28, 0x4B)]
        var n = 0
        for i in 0..<(w * h) {
            let r = Int(data[i * 4]), g = Int(data[i * 4 + 1]), b = Int(data[i * 4 + 2])
            if colors.contains(where: { abs($0.0 - r) < 14 && abs($0.1 - g) < 14 && abs($0.2 - b) < 14 }) { n += 1 }
        }
        return n
    }

    func testPeekTagOnCards() throws {
        let app = launch()
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 10))
        let before = [tagPixels(app.buttons["card.0"]), tagPixels(app.buttons["card.1"])]
        XCTAssertEqual(before, [0, 0], "no tag colors before peeking")
        app.buttons["item.peek"].tap()
        XCTAssertTrue(app.buttons["card.0"].label.contains("透視"))
        sleep(2)
        // The tag is drawn on both cards, so it must be visible in pixels, not only in the label.
        for i in 0..<2 {
            XCTAssertGreaterThan(tagPixels(app.buttons["card.\(i)"]), 150, "peek tag visible on card.\(i)")
        }
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "peek-armed"
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// Opens stage 2 (fog boss) through the debug hooks and checks the toast does not cover the banner.
    func testStageTwoToastDoesNotCoverBanner() throws {
        let app = launch(extra: ["-shop"])
        XCTAssertTrue(app.buttons["shop.next"].waitForExistence(timeout: 10))
        app.buttons["shop.next"].tap()
        // The announcement is short; the line it is written on ("toast", then "say") keeps its place.
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 5))
        let toast = app.staticTexts.matching(NSPredicate(format: "identifier IN {'toast', 'say'}")).firstMatch
        XCTAssertTrue(toast.waitForExistence(timeout: 3))
        let banner = app.descendants(matching: .any)["ruleBanner"]
        XCTAssertTrue(banner.exists)
        XCTAssertTrue(banner.label.contains("蓋著"))
        XCTAssertFalse(toast.frame.intersects(banner.frame), "toast \(toast.frame) covers banner \(banner.frame)")
        // The toast also stays clear of both cards and the bank button.
        for id in ["card.0", "card.1", "bank"] {
            XCTAssertFalse(toast.frame.intersects(app.buttons[id].frame), "toast covers \(id)")
        }
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "stage2-toast"
        shot.lifetime = .keepAlways
        add(shot)
    }

    // MARK: - Shop

    func testShopBuyRerollAndNextStage() throws {
        let app = launch(extra: ["-shop", "-coins", "10"])
        XCTAssertTrue(app.buttons["shop.next"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.descendants(matching: .any)["shop.breakdown"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["shop.preview"].label.contains("濃霧"), "next-stage boss preview")
        let title0 = app.descendants(matching: .any)["shop.title"].label
        let slot0 = app.buttons["shop.blessing.0"].label

        // Buy an item (透視 $3), double tap: bought once.
        app.buttons["shop.item.peek"].doubleTap()
        XCTAssertTrue(app.buttons["shop.item.peek"].label.contains("有 2 個"), app.buttons["shop.item.peek"].label)
        XCTAssertNotEqual(app.descendants(matching: .any)["shop.title"].label, title0, "coins went down")

        // Reroll: shelf changes (a different first slot, or at least one slot differs).
        usleep(500_000)
        let slotsBefore = (0..<3).map { app.buttons["shop.blessing.\($0)"].label }
        app.buttons["shop.reroll"].tap()
        usleep(500_000)
        let slotsAfter = (0..<3).map { app.buttons["shop.blessing.\($0)"].label }
        XCTAssertNotEqual(slotsBefore, slotsAfter)
        _ = slot0

        app.buttons["shop.next"].tap()
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["shop.next"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["ruleBanner"].label.contains("魔王"))
        // The bought peek is in the item bar: 2 peeks (1 start + 1 bought).
        XCTAssertTrue(app.buttons["item.peek"].label.contains("2 個"), app.buttons["item.peek"].label)
    }

    /// Kill and relaunch: `-qaSave` (no `-seed`) re-opens save-qa.json untouched, so the shop comes back as it was.
    func testShopSurvivesKillAndRelaunchWithQaSave() throws {
        let app = launch(extra: ["-shop", "-coins", "10"])
        XCTAssertTrue(app.buttons["shop.next"].waitForExistence(timeout: 10))
        app.buttons["shop.item.peek"].tap()
        usleep(500_000)
        app.buttons["shop.reroll"].tap()
        usleep(500_000)
        let slots = (0..<3).map { app.buttons["shop.blessing.\($0)"].label }
        let title = app.descendants(matching: .any)["shop.title"].label
        app.terminate()

        let again = XCUIApplication()
        again.launchArguments = LocaleArgs.zhHant + ["-qaSave", "-noAds", "-today", "20261116"]
        again.launch()
        XCTAssertTrue(again.buttons["shop.next"].waitForExistence(timeout: 10), "shop reopens")
        XCTAssertEqual((0..<3).map { again.buttons["shop.blessing.\($0)"].label }, slots, "same shelf")
        XCTAssertEqual(again.descendants(matching: .any)["shop.title"].label, title)
        XCTAssertTrue(again.buttons["shop.item.peek"].label.contains("有 2 個"))
    }

    /// 02 §4.1: buying must not move the list (the sheet used to swap between a scrolling and a static variant).
    func testShopKeepsScrollPositionAfterPurchase() throws {
        let app = launch(extra: ["-shop", "-coins", "30"])
        XCTAssertTrue(app.buttons["shop.next"].waitForExistence(timeout: 10))
        let top = XCTAttachment(screenshot: app.screenshot())
        top.name = "shop-top"
        top.lifetime = .keepAlways
        add(top)
        if !app.buttons["shop.item.peek"].isHittable {
            app.descendants(matching: .any)["shop.title"].swipeUp()
            usleep(600_000)
        }
        XCTAssertTrue(app.buttons["shop.item.peek"].isHittable, "item row reachable")
        let before = app.buttons["shop.item.peek"].frame.minY
        let shot1 = XCTAttachment(screenshot: app.screenshot())
        shot1.name = "shop-scrolled-before"
        shot1.lifetime = .keepAlways
        add(shot1)
        app.buttons["shop.item.peek"].tap()
        usleep(700_000)
        let shot2 = XCTAttachment(screenshot: app.screenshot())
        shot2.name = "shop-scrolled-after"
        shot2.lifetime = .keepAlways
        add(shot2)
        XCTAssertEqual(app.buttons["shop.item.peek"].frame.minY, before, accuracy: 2, "list did not jump")
        XCTAssertTrue(app.buttons["shop.item.peek"].label.contains("有 2 個"))
    }

    func testShopSlotBoughtShowsAsPurchased() throws {
        let app = launch(extra: ["-shop", "-coins", "30"])
        XCTAssertTrue(app.buttons["shop.blessing.0"].waitForExistence(timeout: 10))
        let before = app.buttons["shop.blessing.0"].label
        app.buttons["shop.blessing.0"].tap()
        usleep(400_000)
        let after = app.descendants(matching: .any)["shop.blessing.0"].label
        XCTAssertNotEqual(before, after)
        XCTAssertTrue(after.contains("已購買"), after)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "shop-bought"
        shot.lifetime = .keepAlways
        add(shot)
    }

    // MARK: - Difficulty

    func testDifficultySheetLockedLevelsCannotBePicked() throws {
        let app = launch()
        XCTAssertTrue(app.buttons["topbar.level"].waitForExistence(timeout: 10))
        app.buttons["topbar.level"].tap()
        XCTAssertTrue(app.buttons["difficulty.0"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["difficulty.0"].isEnabled)
        for i in 1...5 {
            XCTAssertFalse(app.buttons["difficulty.\(i)"].isEnabled, "level \(i) is locked")
            XCTAssertTrue(app.buttons["difficulty.\(i)"].label.contains("解鎖"))
        }
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "difficulty"
        shot.lifetime = .keepAlways
        add(shot)
        app.buttons["difficulty.cancel"].tap()
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["difficulty.0"].exists)
    }

    func testUnlockedLevelAsksBeforeAbandoningAndStartsNewRun() throws {
        // Stage 3 is a run in progress; unlock 2 makes levels 1 and 2 pickable.
        let app = launch(extra: ["-unlock", "2", "-stage", "3"])
        app.buttons["topbar.level"].tap()
        XCTAssertTrue(app.buttons["difficulty.2"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["difficulty.2"].isEnabled)
        XCTAssertFalse(app.buttons["difficulty.3"].isEnabled)
        // On a short screen the list scrolls: bring the level into view first.
        if !app.buttons["difficulty.2"].isHittable { app.buttons["difficulty.1"].swipeUp() }
        app.buttons["difficulty.2"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["difficulty.confirmText"].waitForExistence(timeout: 2))
        // The confirmation is pinned in the footer: fully on screen and tappable on any screen size (iPhone SE).
        let window = app.windows.firstMatch.frame
        for id in ["difficulty.confirmCancel", "difficulty.confirm"] {
            XCTAssertTrue(app.buttons[id].isHittable, id)
            XCTAssertTrue(window.contains(app.buttons[id].frame), "\(id) inside the screen")
        }
        XCTAssertTrue(window.contains(app.descendants(matching: .any)["difficulty.confirmText"].frame))
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "difficulty-confirm"
        shot.lifetime = .keepAlways
        add(shot)
        app.buttons["difficulty.confirmCancel"].tap()
        XCTAssertFalse(app.buttons["difficulty.confirm"].exists)
        app.buttons["difficulty.2"].tap()
        app.buttons["difficulty.confirm"].tap()
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["topbar.level"].label.contains("老手"))
        XCTAssertTrue(app.staticTexts["第 1 關 / 6"].exists)
    }

    // MARK: - Result sheet, unlock, endless

    func testWinResultUnlocksAndContinuesIntoEndless() throws {
        let app = launch(extra: ["-stage", "6", "-shop"])
        XCTAssertTrue(app.buttons["result.endless"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.descendants(matching: .any)["result.unlock"].exists, "level 0 cleared: unlock note")
        XCTAssertTrue(app.buttons["result.nextLevel"].exists)
        XCTAssertTrue(app.buttons["result.retry"].exists)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "result-win"
        shot.lifetime = .keepAlways
        add(shot)
        app.buttons["result.endless"].tap()
        XCTAssertTrue(app.buttons["shop.next"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.buttons["shop.next"].label, "前往第 7 關")
        app.buttons["shop.next"].tap()
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["無盡 第 7 關"].exists)
    }

    func testFailResultButtonMatrix() throws {
        let app = launch(extra: ["-stage", "3", "-fail"])
        XCTAssertTrue(app.buttons["result.retry"].waitForExistence(timeout: 10))
        // 2.3: the challenge is the main button, with the picture beside it.
        XCTAssertTrue(app.buttons["result.challenge"].exists)
        XCTAssertGreaterThan(app.buttons["result.challenge"].frame.width, 200)
        XCTAssertTrue(app.descendants(matching: .any)["result.best"].exists)
        for id in ["result.changeLevel", "result.new", "result.retry"] {
            XCTAssertTrue(app.buttons[id].isHittable, id)
        }
        XCTAssertFalse(app.buttons["result.endless"].exists)
        app.buttons["result.changeLevel"].tap()
        XCTAssertTrue(app.buttons["difficulty.cancel"].waitForExistence(timeout: 3))
        app.buttons["difficulty.cancel"].tap()
        XCTAssertTrue(app.buttons["result.retry"].waitForExistence(timeout: 3), "cancel returns to the result sheet")
        app.buttons["result.retry"].tap()
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["第 1 關 / 6"].exists)
    }

    // MARK: - Bosses, rules, blessings on screen

    func testFogBossCoversOneCard() throws {
        let app = launch(extra: ["-stage", "2"])
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 10))
        let labels = [app.buttons["card.0"].label, app.buttons["card.1"].label]
        XCTAssertEqual(labels.filter { $0.contains("蓋住的牌") }.count, 1, "\(labels)")
        XCTAssertTrue(app.descendants(matching: .any)["ruleBanner"].label.contains("魔王"))
    }

    func testCrushBossHalvesScoreOnBoom() throws {
        let app = launch(extra: ["-stage", "6", "-value", "40", "-boomPair", "-shield", "0"])
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.descendants(matching: .any)["ruleBanner"].label.contains("減半"))
        app.buttons["card.0"].tap()
        // The score stays; the passing message (3 s) is checked in DuelTests, where no slow computer can miss it.
        let halved = expectation(for: NSPredicate(format: "label == %@", "分數 20"), evaluatedWith: app.staticTexts["score"])
        wait(for: [halved], timeout: 15)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "crush-toast"
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testGritToast() throws {
        let app = launch(extra: ["-blessings", "grit", "-streak", "4", "-boomPair", "-shield", "0"])
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 10))
        app.buttons["card.0"].tap()
        let toast = app.staticTexts["toast"]
        XCTAssertTrue(toast.waitForExistence(timeout: 5))
        XCTAssertTrue(toast.label.contains("不屈發動：連中 4 → 2"), toast.label)
        let banner = app.descendants(matching: .any)["ruleBanner"]
        XCTAssertFalse(toast.frame.intersects(banner.frame))
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "grit-toast"
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testDefuseToastAndChips() throws {
        let app = launch(extra: ["-blessings", "defuse,add,add", "-boomPair", "-shield", "0"])
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["祝福 加碼 2 層"].exists || app.descendants(matching: .any)["祝福 加碼 2 層"].exists)
        app.buttons["card.0"].tap()
        let toast = app.staticTexts["toast"]
        XCTAssertTrue(toast.waitForExistence(timeout: 5))
        XCTAssertTrue(toast.label.contains("勾銷"), toast.label)
    }

    func testAccessibilityIdentifiersExist() throws {
        let app = launch()
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 10))
        for id in ["card.1", "item.shield", "item.peek", "item.roll", "bank"] {
            XCTAssertTrue(app.buttons[id].exists, id)
        }
        XCTAssertFalse(app.buttons["item.dbl"].exists, "only owned items are shown")
        XCTAssertTrue(app.staticTexts["score"].exists)
        XCTAssertTrue(app.descendants(matching: .any)["picks"].exists)
    }

    // MARK: - Daily challenge (Phase 4)

    private func chipLabel(_ app: XCUIApplication) -> String {
        app.descendants(matching: .any)["topbar.day"].label
    }

    private func cardState(_ app: XCUIApplication) -> [String] {
        [app.buttons["card.0"].label, app.buttons["card.1"].label,
         app.descendants(matching: .any)["picks"].label]
    }

    private func screenshot(_ app: XCUIApplication, _ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
        // `TEST_RUNNER_SHOTS_DIR=<dir> xcodebuild test ...` also saves each screenshot as a PNG there (manual QA).
        if let dir = ProcessInfo.processInfo.environment["SHOTS_DIR"] {
            let device = ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"] ?? "sim"
            let safe = "\(device)-\(name)".replacingOccurrences(of: " ", with: "_")
            try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
            try? app.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent(safe + ".png"))
        }
    }

    /// Plays on (higher danger first, through shops) until the out-of-picks panel shows.
    private func playUntilFailSheet(_ app: XCUIApplication) {
        var n = 0
        while !app.buttons["fail.end"].exists, n < 150 {
            n += 1
            if app.buttons["shop.next"].exists { app.buttons["shop.next"].tap(); continue }
            if app.buttons["result.retry"].exists { return }
            let d0 = danger(of: app.buttons["card.0"].label)
            let d1 = danger(of: app.buttons["card.1"].label)
            _ = pick(app, d1 > d0 ? 1 : 0)
            _ = app.buttons["fail.end"].waitForExistence(timeout: 0.3)
        }
    }

    /// Taps ? and waits for the rules panel. A tap swallowed right after launch is recorded (not hidden) and retried once.
    private func openMenu(_ app: XCUIApplication) {
        app.buttons["topbar.menu"].tap()
        if !app.buttons["rules.close"].waitForExistence(timeout: 2) {
            lostTaps += 1
            print("LOST TAP on topbar.menu hittable=\(app.buttons["topbar.menu"].isHittable)")
            app.buttons["topbar.menu"].tap()
        }
        XCTAssertTrue(app.buttons["rules.close"].waitForExistence(timeout: 3), "the rules panel opens")
    }

    /// The result first, the system's prompt a few seconds later, and not while the share sheet is open.
    private func finishARunThatWantsAReview() -> XCUIApplication {
        let app = launch(extra: ["-reviewAsk", "-picks", "1", "-boomPair", "-shield", "0"])
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 10))
        _ = pick(app, 0)
        XCTAssertTrue(app.buttons["fail.end"].waitForExistence(timeout: 6))
        app.buttons["fail.end"].tap()
        XCTAssertTrue(app.buttons["result.retry"].waitForExistence(timeout: 6))
        return app
    }

    func testReviewPromptComesAfterTheResultWasSeen() {
        let app = finishARunThatWantsAReview()
        XCTAssertTrue(app.buttons["result.retry"].isHittable, "the result comes first")
        sleep(6)
        screenshot(app, "review-prompt")
        XCTAssertFalse(app.buttons["result.retry"].isHittable, "the prompt is over the result")
    }

    func testNoReviewPromptOverTheShareSheet() {
        let app = finishARunThatWantsAReview()
        app.buttons["result.share"].tap()
        sleep(6)
        screenshot(app, "review-share")
        XCTAssertTrue(app.otherElements["ActivityListView"].exists || app.navigationBars["UIActivityContentView"].exists)
    }

    func testReviewAndFeedbackButtonsAreInTheMenu() {
        let app = launch()
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 10))
        app.buttons["topbar.menu"].tap()
        for id in ["rules.review", "rules.feedback"] {
            XCTAssertTrue(app.buttons[id].waitForExistence(timeout: 5), id)
            XCTAssertTrue(app.buttons[id].isHittable, id)
        }
        screenshot(app, "rules-review")
        app.buttons["rules.feedback"].tap()          // no Mail on the simulator: the support page opens instead
        XCTAssertTrue(XCUIApplication(bundleIdentifier: "com.apple.mobilesafari").wait(for: .runningForeground, timeout: 15)
            || XCUIApplication(bundleIdentifier: "com.apple.mobilemail").state == .runningForeground)
    }

    func testSwitchToDailyAndBackKeepsBothRuns() throws {
        // A free seed other than today's date, or both modes would deal the same deck.
        let app = launch(seed: "4242")
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["mode.free"].isSelected)
        XCTAssertTrue(app.buttons["topbar.level"].exists)
        XCTAssertFalse(app.descendants(matching: .any)["topbar.day"].exists)

        let freeStart = cardState(app)
        XCTAssertTrue(pick(app, 0))                       // one pick in free play (a shield may keep the hand count)
        let free = cardState(app)
        XCTAssertNotEqual(free, freeStart)

        app.buttons["mode.daily"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["topbar.day"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["mode.daily"].isSelected)
        XCTAssertEqual(chipLabel(app), "今日挑戰，11/16，第 1 次")
        XCTAssertFalse(app.buttons["topbar.level"].exists, "difficulty is free play only")
        let freshDaily = cardState(app)
        XCTAssertTrue(freshDaily[2].contains("剩 7 手"), freshDaily[2])
        screenshot(app, "daily-main")

        XCTAssertTrue(pick(app, 1))
        let daily = cardState(app)
        XCTAssertNotEqual(daily, freshDaily)
        XCTAssertNotEqual(daily, free)

        app.buttons["mode.free"].tap()
        XCTAssertTrue(app.buttons["topbar.level"].waitForExistence(timeout: 3))
        XCTAssertEqual(cardState(app), free, "free run is where it was left")
        app.buttons["mode.daily"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["topbar.day"].waitForExistence(timeout: 3))
        XCTAssertEqual(cardState(app), daily, "daily run is where it was left")
        XCTAssertEqual(chipLabel(app), "今日挑戰，11/16，第 1 次", "switching is not an attempt")
    }

    func testDailyAbandonAdvancesAttemptThenFailResultCanBeCopied() throws {
        let app = launch(extra: ["-daily"])
        XCTAssertTrue(app.descendants(matching: .any)["topbar.day"].waitForExistence(timeout: 10))
        XCTAssertEqual(chipLabel(app), "今日挑戰，11/16，第 1 次")

        openMenu(app)
        XCTAssertTrue(app.buttons["rules.mute"].exists)
        XCTAssertTrue(app.buttons["rules.abandon"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.buttons["rules.abandon"].label, "放棄（算一次）")
        XCTAssertTrue(waitHittable(app.buttons["rules.abandon"]), "the sheet has stopped sliding")
        app.buttons["rules.abandon"].tap()
        // The confirmation is inside the sheet (no system alert) and fully on screen.
        if !app.descendants(matching: .any)["rules.confirmText"].waitForExistence(timeout: 2) {
            lostTaps += 1                                  // recorded, not hidden: one retry
            print("LOST TAP on rules.abandon")
            app.buttons["rules.abandon"].tap()
        }
        XCTAssertTrue(app.descendants(matching: .any)["rules.confirmText"].waitForExistence(timeout: 3))
        let window = app.windows.firstMatch.frame
        for id in ["rules.abandonCancel", "rules.abandonConfirm"] {
            XCTAssertTrue(waitHittable(app.buttons[id]), id)
            XCTAssertTrue(window.contains(app.buttons[id].frame), id)
        }
        screenshot(app, "rules-abandon-confirm")
        app.buttons["rules.abandonCancel"].tap()
        XCTAssertTrue(app.buttons["rules.abandon"].exists, "cancel goes back to the rules sheet")
        XCTAssertEqual(chipLabel(app), "今日挑戰，11/16，第 1 次")
        app.buttons["rules.abandon"].tap()
        app.buttons["rules.abandonConfirm"].tap()
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["rules.abandon"].exists)
        XCTAssertEqual(chipLabel(app), "今日挑戰，11/16，第 2 次", "abandoning, even with no pick made, counts")

        // Play attempt 2 to the end: the result sheet says so, explains the daily rule and copies.
        playUntilFailSheet(app)
        XCTAssertTrue(app.buttons["fail.end"].waitForExistence(timeout: 5))
        app.buttons["fail.end"].tap()
        XCTAssertTrue(app.buttons["result.retry"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["result.dailyHint"].exists)
        XCTAssertTrue(app.buttons["result.copy"].exists)
        XCTAssertTrue(app.buttons["result.free"].exists)
        XCTAssertEqual(app.buttons["result.retry"].label, "再挑戰一次（第 3 次）")
        let share = app.descendants(matching: .any)["result.shareText"].label
        XCTAssertTrue(share.hasPrefix("INTUITION++ 11/16 今日挑戰\n第 2 次挑戰，止步第 "), share)
        XCTAssertTrue(share.contains("🟥"), share)
        screenshot(app, "daily-fail-result")
        app.buttons["result.copy"].tap()
        XCTAssertTrue(app.staticTexts["toast"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.staticTexts["toast"].label, "已複製戰績")
        XCTAssertEqual(app.buttons["result.copy"].label, "已複製")
        app.buttons["result.retry"].tap()
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 3))
        XCTAssertEqual(chipLabel(app), "今日挑戰，11/16，第 3 次")
        XCTAssertLessThanOrEqual(lostTaps, 1)
    }

    func testDailyWinResult() throws {
        let app = launch(extra: ["-daily", "-stage", "6", "-shop"])
        XCTAssertTrue(app.buttons["result.endless"].waitForExistence(timeout: 10))
        for id in ["result.share", "result.retry", "result.free"] {
            XCTAssertTrue(app.buttons[id].isHittable, id)
        }
        XCTAssertFalse(app.descendants(matching: .any)["result.dailyHint"].exists, "the explanation is for a fail")
        XCTAssertTrue(app.descendants(matching: .any)["result.shareText"].label
            .hasPrefix("INTUITION++ 11/16 今日挑戰\n第 1 次挑戰破關 · 總分 "))
        screenshot(app, "daily-win-result")
        app.buttons["result.free"].tap()
        XCTAssertTrue(app.buttons["topbar.level"].waitForExistence(timeout: 3), "去自由練習")
        XCTAssertTrue(app.buttons["mode.free"].isSelected)
    }

    func testMuteToggleInMenu() throws {
        let app = launch()
        openMenu(app)
        XCTAssertEqual(app.buttons["rules.mute"].label, "關閉音效")
        app.buttons["rules.mute"].tap()
        XCTAssertEqual(app.buttons["rules.mute"].label, "開啟音效")
        app.buttons["rules.close"].tap()
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 3))
        XCTAssertLessThanOrEqual(lostTaps, 1)
    }

    /// Kill and relaunch (`-qaSave`, no `-seed`): the daily run comes back in daily mode, same day.
    func testDailyRunResumesAfterRelaunchAndMidnightStartsANewDay() throws {
        let app = launch()
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 10))
        app.buttons["mode.daily"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["topbar.day"].waitForExistence(timeout: 3))
        XCTAssertTrue(pick(app, 0))
        let daily = cardState(app)
        app.terminate()

        let again = XCUIApplication()
        again.launchArguments = LocaleArgs.zhHant + ["-qaSave", "-noAds", "-today", "20261116"]
        again.launch()
        XCTAssertTrue(again.descendants(matching: .any)["topbar.day"].waitForExistence(timeout: 10), "opens in daily mode")
        XCTAssertTrue(again.buttons["mode.daily"].isSelected)
        XCTAssertEqual(cardState(again), daily, "same run, same pair, same picks left")
        XCTAssertEqual(again.descendants(matching: .any)["topbar.day"].label, "今日挑戰，11/16，第 1 次")
        again.terminate()

        // After midnight yesterday's unfinished run is void, and it is not an attempt: still attempt 1.
        let next = XCUIApplication()
        next.launchArguments = LocaleArgs.zhHant + ["-qaSave", "-noAds", "-today", "20261117"]
        next.launch()
        XCTAssertTrue(next.descendants(matching: .any)["topbar.day"].waitForExistence(timeout: 10))
        XCTAssertEqual(next.descendants(matching: .any)["topbar.day"].label, "今日挑戰，11/17，第 1 次")
        XCTAssertTrue(next.descendants(matching: .any)["picks"].label.contains("剩 7 手"))
        next.terminate()

        // And going back to the 16th: that day was never counted, so the next attempt there is still 1.
        let back = XCUIApplication()
        back.launchArguments = LocaleArgs.zhHant + ["-qaSave", "-noAds", "-today", "20261116"]
        back.launch()
        XCTAssertTrue(back.descendants(matching: .any)["topbar.day"].waitForExistence(timeout: 10))
        XCTAssertEqual(back.descendants(matching: .any)["topbar.day"].label, "今日挑戰，11/16，第 1 次")
    }

    /// 02 §11: the switch sits above the scrim, so it works with a sheet open; the shop is still there on return.
    func testModeSwitchWorksWithTheShopOpenAndTheShopComesBack() throws {
        let app = launch(seed: "4242", extra: ["-shop", "-coins", "10"])
        XCTAssertTrue(app.buttons["shop.next"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["mode.daily"].isHittable, "switch is above the scrim")
        let title = app.descendants(matching: .any)["shop.title"].label
        let slots = (0..<3).map { app.buttons["shop.blessing.\($0)"].label }
        screenshot(app, "shop-with-mode-switch")

        app.buttons["mode.daily"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["topbar.day"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["shop.next"].exists, "the daily run has no shop open")
        XCTAssertTrue(app.buttons["card.0"].exists)

        app.buttons["mode.free"].tap()
        XCTAssertTrue(app.buttons["shop.next"].waitForExistence(timeout: 3), "the free-play shop is restored")
        XCTAssertEqual(app.descendants(matching: .any)["shop.title"].label, title)
        XCTAssertEqual((0..<3).map { app.buttons["shop.blessing.\($0)"].label }, slots, "same shelf")
    }

    func testFreePlayResultCanReachDailyThroughTheSwitch() throws {
        let app = launch(seed: "4242", extra: ["-stage", "3", "-fail"])
        XCTAssertTrue(app.buttons["result.retry"].waitForExistence(timeout: 10))
        app.buttons["mode.daily"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["topbar.day"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["result.retry"].exists)
        XCTAssertEqual(chipLabel(app), "今日挑戰，11/16，第 1 次")
    }

    /// 02 §2.1 / §9: the daily chip opens the difficulty sheet; a level starts free play, the daily run stays.
    func testDailyChipOpensDifficultyAndPickingALevelLandsInFreePlayWithTheDailyRunIntact() throws {
        let app = launch(seed: "4242", extra: ["-unlock", "2"])
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 10))
        XCTAssertTrue(pick(app, 0))                         // a free run in progress (twice: a shield may absorb one)
        XCTAssertTrue(pick(app, 0))
        app.buttons["mode.daily"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["topbar.day"].waitForExistence(timeout: 3))
        XCTAssertTrue(pick(app, 1))
        let daily = cardState(app)

        XCTAssertTrue(app.buttons["topbar.day"].label.contains("11/16"))
        app.buttons["topbar.day"].tap()
        XCTAssertTrue(app.buttons["difficulty.1"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["difficulty.1"].isEnabled)
        XCTAssertFalse(app.buttons["difficulty.3"].isEnabled)
        XCTAssertFalse(app.buttons["difficulty.0"].label.contains("目前"), "no current level while in the daily challenge")
        screenshot(app, "daily-chip-difficulty-sheet")
        app.buttons["difficulty.1"].tap()
        // The free run in progress is replaced: the sheet asks first, inside itself.
        XCTAssertTrue(app.descendants(matching: .any)["difficulty.confirmText"].waitForExistence(timeout: 2))
        app.buttons["difficulty.confirm"].tap()

        XCTAssertTrue(app.buttons["topbar.level"].waitForExistence(timeout: 3), "landed in free play")
        XCTAssertTrue(app.buttons["topbar.level"].label.contains("進階"))
        XCTAssertTrue(app.buttons["mode.free"].isSelected)
        XCTAssertTrue(app.descendants(matching: .any)["picks"].label.contains("剩 7 手") ||
                      app.descendants(matching: .any)["picks"].label.contains("剩 6 手"), "a fresh free run")

        app.buttons["mode.daily"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["topbar.day"].waitForExistence(timeout: 3))
        XCTAssertEqual(cardState(app), daily, "the daily run is intact")
        XCTAssertEqual(chipLabel(app), "今日挑戰，11/16，第 1 次", "and nothing was counted")
    }

    // MARK: - Onboarding and rules sheet (Phase 5)

    private func waitHittable(_ el: XCUIElement, timeout: TimeInterval = 5) -> Bool {
        let e = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == true AND hittable == true"), object: el)
        return XCTWaiter().wait(for: [e], timeout: timeout) == .completed
    }

    private func any(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any)[id]
    }

    /// The real elements each step circles (02 §7), as the user sees them.
    private func coachTargets(_ app: XCUIApplication, step: Int) -> [XCUIElement] {
        switch step {
        case 0: return [app.buttons["card.0"], app.buttons["card.1"]]
        case 1: return [app.staticTexts["score"]]
        default: return [app.buttons["bank"]]
        }
    }

    /// Waits (the ring glides for 0.32s) until the ring surrounds every target, within `tolerance` points.
    private func assertHighlight(_ app: XCUIApplication, step: Int, tolerance: CGFloat = 3,
                                 file: StaticString = #filePath, line: UInt = #line) {
        let ring = any(app, "coach.highlight")
        XCTAssertTrue(ring.waitForExistence(timeout: 5), "step \(step + 1): highlight", file: file, line: line)
        let targets = coachTargets(app, step: step)
        let union = targets.dropFirst().reduce(targets[0].frame) { $0.union($1.frame) }
        let deadline = Date().addingTimeInterval(3)
        while Date() < deadline, !ring.frame.insetBy(dx: -tolerance, dy: -tolerance).contains(union) { usleep(100_000) }
        let r = ring.frame
        XCTAssertTrue(r.insetBy(dx: -tolerance, dy: -tolerance).contains(union),
                      "step \(step + 1): highlight \(r) must contain target \(union)", file: file, line: line)
        let window = app.windows.firstMatch.frame
        XCTAssertTrue(window.insetBy(dx: -tolerance, dy: -tolerance).contains(r), "highlight on screen \(r)", file: file, line: line)
        // The ring hugs its target: never more than the 5pt inset plus tolerance beyond it vertically,
        // except the score step, where the target element is only the number inside a taller block.
        if step != 1 {
            XCTAssertLessThanOrEqual(union.minY - r.minY, 5 + tolerance + 12, "ring top hugs the target", file: file, line: line)
            XCTAssertLessThanOrEqual(r.maxY - union.maxY, 5 + tolerance + 12, "ring bottom hugs the target", file: file, line: line)
        }
        // The ring does not swallow its neighbours (rule banner above the score, cards below the meta row, ...).
        let banner = any(app, "ruleBanner").frame, picks = any(app, "picks").frame
        switch step {
        case 1:
            XCTAssertGreaterThanOrEqual(r.minY, banner.maxY - 6, "step \(step + 1): ring \(r) stays below the rule banner \(banner)", file: file, line: line)
            XCTAssertLessThanOrEqual(r.maxY, picks.minY, "step \(step + 1): ring stays above the picks row \(picks)", file: file, line: line)
        case 0:
            XCTAssertGreaterThanOrEqual(r.minY, picks.maxY, "step 1: ring below the meta row", file: file, line: line)
        default: break
        }
        // The callout is fully on screen and does not cover the circled area.
        let card = any(app, "coach.callout")
        XCTAssertTrue(card.exists, file: file, line: line)
        XCTAssertTrue(window.insetBy(dx: -tolerance, dy: -tolerance).contains(card.frame), "callout on screen \(card.frame)", file: file, line: line)
        XCTAssertFalse(card.frame.insetBy(dx: 0, dy: 1).intersects(r.insetBy(dx: 0, dy: 3)), "callout \(card.frame) clear of ring \(r)", file: file, line: line)
    }

    func testOnboardingWalksThreeStepsAlignedThenNeverReturns() throws {
        let app = launch(extra: ["-onboarding"])
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 10))
        XCTAssertFalse(any(app, "coach.callout").exists, "2.3: the first launch is the game itself")
        XCTAssertFalse(app.buttons["item.peek"].exists, "items come after the first stage")
        openMenu(app)
        app.buttons["rules.tour"].tap()
        XCTAssertTrue(any(app, "coach.callout").waitForExistence(timeout: 3))
        for step in 0..<3 {
            assertHighlight(app, step: step)
            XCTAssertTrue(any(app, "coach.text").label.contains("新手導覽 \(step + 1) / 3"), any(app, "coach.text").label)
            XCTAssertEqual(app.buttons["coach.next"].label, step == 2 ? "開始玩" : "下一步")
            XCTAssertEqual(app.buttons["coach.skip"].exists, step < 2, "no skip on the last step")
            screenshot(app, "coach-step-\(step + 1)")
            if step == 0 {
                // Taps outside the callout, even right on a card, must not reach the game.
                let before = cardState(app)
                let c = app.buttons["card.0"].frame
                app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: c.midX, dy: c.midY)).tap()
                sleep(1)
                XCTAssertEqual(cardState(app), before, "the scrim swallows taps")
                XCTAssertTrue(any(app, "coach.callout").exists)
            }
            app.buttons["coach.next"].tap()
        }
        XCTAssertFalse(any(app, "coach.callout").waitForExistence(timeout: 1.5), "finished")
        XCTAssertFalse(any(app, "coach.highlight").exists)
        XCTAssertTrue(pick(app, 0), "the game is playable again")
        app.terminate()

        let again = XCUIApplication()
        again.launchArguments = LocaleArgs.zhHant + ["-qaSave", "-noAds", "-today", "20261116"]
        again.launch()
        XCTAssertTrue(again.buttons["card.0"].waitForExistence(timeout: 10))
        XCTAssertFalse(any(again, "coach.callout").waitForExistence(timeout: 1.5), "completed once, never again")
    }

    func testOnboardingSkipOnStepOneAndReplayFromMenu() throws {
        let app = launch(extra: ["-onboarding"])
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 10))
        openMenu(app)
        app.buttons["rules.tour"].tap()
        XCTAssertTrue(any(app, "coach.callout").waitForExistence(timeout: 3))
        XCTAssertTrue(any(app, "coach.text").label.contains("1 / 3"))
        app.buttons["coach.skip"].tap()
        XCTAssertFalse(any(app, "coach.callout").waitForExistence(timeout: 1.5))
        app.terminate()

        // Skipping counts as done: a relaunch does not show it...
        let again = XCUIApplication()
        again.launchArguments = LocaleArgs.zhHant + ["-qaSave", "-noAds", "-today", "20261116"]
        again.launch()
        XCTAssertTrue(again.buttons["card.0"].waitForExistence(timeout: 10))
        XCTAssertFalse(any(again, "coach.callout").waitForExistence(timeout: 1.5))

        // ...but 「再看導覽」 on the rules panel replays it.
        openMenu(again)
        again.buttons["rules.tour"].tap()
        XCTAssertTrue(any(again, "coach.callout").waitForExistence(timeout: 3))
        XCTAssertFalse(again.buttons["rules.close"].exists)
        assertHighlight(again, step: 0)
        again.buttons["coach.next"].tap()
        assertHighlight(again, step: 1)
        again.buttons["coach.skip"].tap()
        XCTAssertFalse(any(again, "coach.callout").waitForExistence(timeout: 1.5))
        // The game is back: the menu opens again.
        screenshot(again, "after-tour")
        print("MENU \(again.buttons["topbar.menu"].frame) hittable=\(again.buttons["topbar.menu"].isHittable) mode=\(again.buttons.allElementsBoundByIndex.map { "\($0.identifier):\($0.isHittable)" })")
        openMenu(again)
    }

    func testRulesPanelScrollsAndAbandonsInDaily() throws {
        let app = launch(extra: ["-daily"])
        XCTAssertTrue(any(app, "topbar.day").waitForExistence(timeout: 10))
        XCTAssertFalse(any(app, "coach.callout").exists, "a -seed launch skips the onboarding")
        openMenu(app)
        XCTAssertTrue(app.buttons["rules.abandon"].waitForExistence(timeout: 3))
        let window = app.windows.firstMatch.frame
        // The buttons are pinned: on screen before any scrolling (iPhone SE too).
        for id in ["rules.review", "rules.feedback", "rules.mute", "rules.tour", "rules.level", "rules.records", "rules.abandon", "rules.close"] {
            XCTAssertTrue(app.buttons[id].isHittable, id)
            XCTAssertTrue(window.contains(app.buttons[id].frame), id)
        }
        XCTAssertEqual(app.buttons["rules.abandon"].label, "放棄（算一次）")
        XCTAssertTrue(any(app, "rules.targets").label.contains("23、44、73、100、200、310"), any(app, "rules.targets").label)
        screenshot(app, "rules-top")
        let mods = any(app, "rules.dangerTable")
        let before = mods.frame.minY
        app.scrollViews.firstMatch.swipeUp()
        app.scrollViews.firstMatch.swipeUp()
        sleep(1)
        XCTAssertLessThan(mods.frame.minY, before, "the rules scroll")
        screenshot(app, "rules-bottom")
        app.buttons["rules.abandon"].tap()
        XCTAssertTrue(any(app, "rules.confirmText").waitForExistence(timeout: 2))
        app.buttons["rules.abandonConfirm"].tap()
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 3))
        XCTAssertEqual(chipLabel(app), "今日挑戰，11/16，第 2 次", "abandon from the rules sheet counts once")
        XCTAssertLessThanOrEqual(lostTaps, 1)
    }

    func testRulesPanelCloseAndFreePlayWording() throws {
        let app = launch()
        openMenu(app)
        XCTAssertEqual(app.buttons["rules.abandon"].label, "放棄重來")
        screenshot(app, "rules-free-top")
        app.scrollViews.firstMatch.swipeUp()
        app.scrollViews.firstMatch.swipeUp()
        sleep(1)
        screenshot(app, "rules-free-bottom")
        app.buttons["rules.level"].tap()
        XCTAssertTrue(app.buttons["difficulty.cancel"].waitForExistence(timeout: 3), "選擇難度 opens the difficulty sheet")
        app.buttons["difficulty.cancel"].tap()
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 3))
        openMenu(app)
        app.buttons["rules.close"].tap()
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["rules.close"].exists)
    }

    // MARK: - 我的紀錄 (Phase 6)

    private func openDashboard(_ app: XCUIApplication) {
        app.buttons["topbar.records"].tap()
        if !any(app, "dash.title").waitForExistence(timeout: 2) {
            lostTaps += 1
            print("LOST TAP on topbar.records")
            app.buttons["topbar.records"].tap()
        }
        XCTAssertTrue(any(app, "dash.title").waitForExistence(timeout: 3), "the records sheet opens")
    }

    private func tab(_ app: XCUIApplication, _ id: String) {
        app.buttons["dash.tab.\(id)"].tap()
    }

    func testDashboardOpensFromStarAndRulesFooterAndSwitchesAllTabs() throws {
        let app = launch(extra: ["-stats", "sample", "-legacySample"])
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 10))
        openDashboard(app)
        // Real data exists (seeded): no sample, no empty state, tabs shown.
        XCTAssertFalse(any(app, "dash.badge.sample").exists, "no 範例資料 badge over real data")
        XCTAssertFalse(any(app, "dash.empty").exists)
        for t in ["overview", "daily", "levels", "blessings"] { XCTAssertTrue(app.buttons["dash.tab.\(t)"].exists, t) }

        // 總覽
        XCTAssertTrue(any(app, "dash.tile.total").exists)
        XCTAssertTrue(any(app, "dash.tile.unlock").exists)
        for id in ["total", "stage", "pick", "streak", "deep", "coins"] {
            XCTAssertTrue(any(app, "rec.row.\(id)").exists, id)
        }
        XCTAssertTrue(any(app, "rec.row.total").label.contains("1,040"), any(app, "rec.row.total").label)
        XCTAssertTrue(any(app, "rec.row.total").label.contains("下一個目標 1,200"), any(app, "rec.row.total").label)
        XCTAssertTrue(any(app, "rec.row.deep").label.contains("下一個目標 10"), any(app, "rec.row.deep").label)
        XCTAssertTrue(any(app, "dash.tile.deep").label.contains("無盡多打 2 關"), any(app, "dash.tile.deep").label)
        screenshot(app, "dash-overview-populated")
        app.scrollViews.firstMatch.swipeUp()
        XCTAssertTrue(any(app, "dash.total.runs").waitForExistence(timeout: 2))
        screenshot(app, "dash-overview-populated-bottom")

        // 今日挑戰
        tab(app, "daily")
        XCTAssertTrue(any(app, "dash.tile.wins").waitForExistence(timeout: 2))
        XCTAssertTrue(any(app, "dash.tile.wins").label.contains("7 / 10"), any(app, "dash.tile.wins").label)
        screenshot(app, "dash-daily-populated")
        // The chart and the calendar sit below the tiles: on a small screen scroll to them (lazy grid).
        for _ in 0..<3 where !any(app, "dash.day.20261116").exists { app.scrollViews.firstMatch.swipeUp() }
        XCTAssertTrue(any(app, "dash.day.20261116").exists, "today is in the calendar")
        XCTAssertTrue(any(app, "dash.tries").exists, "sample today has 3 attempts")
        XCTAssertTrue(any(app, "dash.tries").label.contains("第 3 次"), any(app, "dash.tries").label)
        app.scrollViews.firstMatch.swipeUp()
        sleep(1)
        screenshot(app, "dash-daily-populated-bottom")

        // 難度
        tab(app, "levels")
        XCTAssertTrue(any(app, "dash.level.daily").waitForExistence(timeout: 2))
        
        XCTAssertTrue(any(app, "dash.level.daily").exists)
        XCTAssertTrue(any(app, "dash.level.5").label.contains("未解鎖"), any(app, "dash.level.5").label)
        screenshot(app, "dash-levels-populated")

        // 祝福
        tab(app, "blessings")
        XCTAssertTrue(any(app, "dash.blessing.add").waitForExistence(timeout: 2))
        XCTAssertTrue(any(app, "dash.blessing.add").exists)
        XCTAssertTrue(any(app, "dash.blessing.add").label.contains("8%"), any(app, "dash.blessing.add").label)
        screenshot(app, "dash-blessings-populated")

        // 舊版紀錄 -> the existing DailyRecordsView
        let legacy = app.buttons["dash.legacy"]
        XCTAssertTrue(legacy.exists)
        legacy.tap()
        XCTAssertTrue(app.navigationBars.firstMatch.waitForExistence(timeout: 3), "the old DailyRecordsView opens")
        // Oldest first in the data (as the old writer stores it), newest first on screen.
        let newest = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "2025年10月2日")).firstMatch
        let middle = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "2025年9月5日")).firstMatch
        let oldest = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "2025年8月30日")).firstMatch
        XCTAssertTrue(newest.waitForExistence(timeout: 3))
        XCTAssertTrue(middle.exists && oldest.exists)
        XCTAssertLessThan(newest.frame.minY, middle.frame.minY)
        XCTAssertLessThan(middle.frame.minY, oldest.frame.minY)
        screenshot(app, "dash-legacy")
        app.navigationBars.firstMatch.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["dash.close"].waitForExistence(timeout: 3))

        app.buttons["dash.close"].tap()
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 3))
        XCTAssertFalse(any(app, "dash.title").exists)

        // From the rules panel footer.
        openMenu(app)
        app.buttons["rules.records"].tap()
        XCTAssertTrue(any(app, "dash.title").waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["rules.close"].exists, "the rules panel gave way")
        XCTAssertTrue(app.buttons["dash.close"].isHittable)
        app.buttons["dash.close"].tap()
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 3))
        XCTAssertLessThanOrEqual(lostTaps, 1)
    }

    func testDashboardEmptyStateOffersLabelledSampleData() throws {
        let app = launch()
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 10))
        openDashboard(app)
        // No data: the empty state, no tabs, no badge.
        XCTAssertTrue(any(app, "dash.empty").exists)
        XCTAssertFalse(any(app, "dash.badge.sample").exists)
        XCTAssertFalse(app.buttons["dash.tab.overview"].exists)
        XCTAssertTrue(app.buttons["dash.start"].exists)
        XCTAssertFalse(app.buttons["dash.legacy"].exists, "no old records, no 舊版紀錄 link")
        screenshot(app, "dash-empty")

        app.buttons["dash.sample"].tap()
        XCTAssertTrue(any(app, "dash.badge.sample").waitForExistence(timeout: 2), "the sample is labelled")
        XCTAssertEqual(any(app, "dash.badge.sample").label, "範例資料，不是你的紀錄")
        XCTAssertTrue(app.buttons["dash.back"].exists)
        XCTAssertTrue(any(app, "rec.row.total").exists)
        XCTAssertFalse(any(app, "rec.row.total.new").exists)
        screenshot(app, "dash-sample-overview")
        for (t, shotName) in [("daily", "dash-sample-daily"), ("levels", "dash-sample-levels"), ("blessings", "dash-sample-blessings")] {
            tab(app, t)
            XCTAssertTrue(any(app, "dash.badge.sample").exists, "the badge stays on every tab")
            sleep(1)
            screenshot(app, shotName)
        }

        app.buttons["dash.back"].tap()
        XCTAssertTrue(any(app, "dash.empty").waitForExistence(timeout: 2), "看我的紀錄 goes back to the real (empty) data")
        XCTAssertFalse(any(app, "dash.badge.sample").exists)
        app.buttons["dash.start"].tap()
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 3))
    }

    func testLegacyLinkShowsInTheEmptyStateWhenOldRecordsExist() throws {
        let app = launch(extra: ["-legacySample"])
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 10))
        openDashboard(app)
        XCTAssertTrue(any(app, "dash.empty").exists)
        XCTAssertTrue(app.buttons["dash.legacy"].exists, "old records stay reachable before the first new run")
    }

    func testRecordPillAppearsOncePerRecordOnASecondRun() throws {
        // Every record is 1 from an earlier run, so this is not a first run.
        let app = launch(extra: ["-stats", "low"])
        XCTAssertTrue(app.buttons["card.0"].waitForExistence(timeout: 10))
        XCTAssertFalse(any(app, "rec.pill").exists)
        var seen: [String] = []
        var shot = false
        var picks = 0
        while picks < 14, !app.buttons["fail.end"].exists, !app.buttons["shop.next"].exists, !app.buttons["result.retry"].exists {
            picks += 1
            let d0 = danger(of: app.buttons["card.0"].label)
            let d1 = danger(of: app.buttons["card.1"].label)
            _ = pick(app, d1 < d0 ? 1 : 0)           // the safer card
            let pill = any(app, "rec.pill")
            if pill.exists {
                let label = pill.label
                if seen.last != label { seen.append(label) }
                if !shot { shot = true; screenshot(app, "record-pill") }
            }
        }
        print("PILLS: \(seen)")
        XCTAssertFalse(seen.isEmpty, "a record was broken, so a pill showed")
        XCTAssertTrue(seen.allSatisfy { $0.hasPrefix("★ 新紀錄　") }, "\(seen)")
        let names = seen.map { $0.replacingOccurrences(of: "★ 新紀錄　", with: "").split(separator: " ").first.map(String.init) ?? "" }
        XCTAssertEqual(names.count, Set(names).count, "one pill per record per run: \(seen)")
    }

    func testResultSheetListsTheRecordsTheRunBroke() throws {
        // Stage 4 failed with 50 on the board: total and 最多過關數 beat the old records of 1.
        let app = launch(extra: ["-stats", "low", "-stage", "4", "-value", "50", "-fail"])
        XCTAssertTrue(app.buttons["result.retry"].waitForExistence(timeout: 10))
        let line = any(app, "result.records")
        XCTAssertTrue(line.waitForExistence(timeout: 2))
        XCTAssertTrue(line.label.hasPrefix("這局打破 2 項個人紀錄："), line.label)
        XCTAssertTrue(line.label.contains("單局最高總分"), line.label)
        XCTAssertTrue(line.label.contains("最多過關數 3"), line.label)
        screenshot(app, "result-broken-records")
    }

    func testResultSheetOnAFirstRunHasNoRecordLine() throws {
        let app = launch(extra: ["-stage", "4", "-value", "50", "-fail"])
        XCTAssertTrue(app.buttons["result.retry"].waitForExistence(timeout: 10))
        XCTAssertFalse(any(app, "result.records").exists, "a first run breaks nothing")
    }
}
