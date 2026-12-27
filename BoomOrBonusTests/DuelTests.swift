//
//  DuelTests.swift
//  BoomOrBonusTests
//
//  2.3: the friend challenge (log, link), what the widget is told, the tap that skips a result, and old saves.
//

import SwiftUI
import XCTest
@testable import BoomOrBonus

@MainActor
final class DuelTests: XCTestCase {

    private func pick(_ p: Double, delta: Int = 10, hit: Bool = false) -> BestPick {
        BestPick(stage: 3, danger: 4, p: p, op: .mul, n: 3, delta: delta, to: delta + 5, hit: hit)
    }

    private func makeVM(_ store: SaveStore = SaveStore(url: nil), seed: UInt32? = nil, mode: Mode = .daily, today: Int = 20261116,
                        sleeper: @escaping GameViewModel.Sleeper = { _ in await Task.yield() }) -> GameViewModel {
        GameViewModel(store: store, launchSeed: seed, sleeper: sleeper, reduceMotion: { false }, feedbackEnabled: false,
                      randomSeed: { 777 }, today: { today }, defaultMode: mode)
    }

    /// Plays card 0 until the run is over, without the revive.
    private func playOut(_ vm: GameViewModel) async {
        for _ in 0..<600 {
            switch vm.sheet {
            case .result: return
            case .fail: vm.endRun()
            case .shop: vm.nextStage()
            default: if GameEngine.canClear(vm.run) { vm.bank() } else { vm.pick(0) }
            }
            await vm.waitUntilSettled()
        }
        XCTFail("the run did not end")
    }

    // MARK: Log

    func testTheBoldestPickWinsAndAClearingPickCountsMore() {
        var log = DuelLog()
        log.note(pick(0.4), target: 100)
        log.note(pick(0.25), target: 100)
        XCTAssertEqual(log.best?.p, 0.4)
        log.note(pick(0.25, delta: 60, hit: true), target: 100)
        XCTAssertEqual(log.best?.p, 0.25)
        log.note(pick(0.6, delta: 20), target: 100)
        XCTAssertEqual(log.best?.p, 0.6)
    }

    func testNothingIsAddedAfterAFailedStageOrStageSix() {
        var log = DuelLog()
        log.endStage(score: 30, mark: 1)
        log.endStage(score: 12, mark: 0)
        log.endStage(score: 99, mark: 2)
        log.note(pick(0.6), target: 10)
        XCTAssertEqual(log.scores, [30, 12])
        XCTAssertEqual(log.marks, [1, 0])
        XCTAssertNil(log.best)
        XCTAssertEqual(log.cleared, 1)
        XCTAssertEqual(log.total, 42)

        var six = DuelLog()
        for _ in 0..<8 { six.endStage(score: 10, mark: 1) }
        XCTAssertEqual(six.scores.count, 6)
    }

    // MARK: Link

    func testCodeIsTheFormatOfTheWebPage() {
        var log = DuelLog()
        log.endStage(score: 100, mark: 1)
        log.endStage(score: 155, mark: 1)
        log.note(BestPick(stage: 3, danger: 4, p: 0.6, op: .mul, n: 3, delta: 240, to: 333, hit: true), target: 200)
        log.endStage(score: 200, mark: 0)
        let link = DuelLink(daily: false, seed: 0x3039, lv: 0, log: log)
        XCTAssertEqual(link.code, "1-f-9ix-0-2s.4b.5k-110-3.4.1o.m.8c.6o.99.1")
        XCTAssertEqual(link.url.absoluteString, "https://changch223.github.io/intuition/zh-Hant/?c=" + link.code)
        XCTAssertEqual(link.shareURL.absoluteString, link.url.absoluteString + "&s=share")
    }

    func testThePlayPageFollowsTheAppLanguage() {
        func folder(_ l: String?) -> String { String(AppLinks.playPage(language: l).dropFirst("https://changch223.github.io/intuition/".count)) }
        XCTAssertEqual(["ja", "en", "ru", "zh-Hans", "zh-Hant", "zh-HK", "de", "fr", "es", "ko", "pt-BR", "it", nil].map(folder),
                       ["ja/", "en/", "ru/", "zh-Hans/", "zh-Hant/", "zh-Hant/", "de/", "fr/", "es/", "ko/", "pt-BR/", "en/", "en/"])
        XCTAssertEqual(AppLinks.feedbackMail(version: "2.4", system: "26.1").absoluteString,
                       "mailto:irairappo@gmail.com?subject=INTUITION++%202.4&body=%0A%0A---%0AINTUITION++%202.4%20/%20iOS%2026.1")
    }

    func testNoLinkForAnOpenOrEmptyAttempt() {
        let run = GameEngine.newRun(seed: 5, lv: 0, mode: .free)
        XCTAssertNil(DuelLink(run: run, log: nil))
        var log = DuelLog()
        log.endStage(score: 20, mark: 1)
        XCTAssertNil(DuelLink(run: run, log: log), "still being played")
        var zero = DuelLog()
        zero.endStage(score: 0, mark: 0)
        XCTAssertNil(DuelLink(run: run, log: zero))
    }

    func testPlayedRunsGiveALinkThePageAccepts() async throws {
        // The page's own pattern (game.js, Link.parse).
        let re = try NSRegularExpression(pattern: "^1-([df])-([0-9a-z]{1,7})-([0-5])-([0-9a-z]{1,7}(?:\\.[0-9a-z]{1,7}){0,5})-([12]{6}|[12]{0,5}0)-(0|[1-6]\\.[1-4]\\.[0-9a-z]{1,2}\\.[am]\\.[0-9a-z]{1,5}\\.[0-9a-z]{1,7}\\.[0-9a-z]{1,7}\\.[01])$")
        var links = 0
        for seed in UInt32(1)...25 {
            let vm = makeVM(seed: seed &* 104_729, mode: .free)
            await playOut(vm)
            XCTAssertEqual(vm.duelLog?.scores.count, vm.duelLog?.marks.count)
            guard let code = vm.duelLink?.code else { continue }
            links += 1
            XCTAssertNotNil(re.firstMatch(in: code, range: NSRange(code.startIndex..., in: code)), code)
        }
        XCTAssertGreaterThan(links, 15)
    }

    // MARK: Daily: the first attempt is the one that counts

    func testTheFirstDailyAttemptIsKeptAcrossARetry() async {
        let store = SaveStore(url: nil)
        let vm = makeVM(store)
        await playOut(vm)
        let first = vm.duelLog
        XCTAssertNotNil(first)
        XCTAssertEqual(store.data.daily[20261116]?.first, first)
        vm.retrySameDeck()
        for _ in 0..<600 where vm.sheet != .result {
            if vm.sheet == .fail { vm.endRun() } else if vm.sheet == .shop { vm.nextStage() }
            else if GameEngine.canClear(vm.run) { vm.bank() } else { vm.pick(1) }
            await vm.waitUntilSettled()
        }
        XCTAssertEqual(vm.duelLog, first, "a deck you know is no challenge")
        XCTAssertEqual(store.data.daily[20261116]?.first, first)
    }

    // MARK: Old saves

    func testADailyRecordAndARunOf22DecodeWithoutTheNewFields() throws {
        var rec = DailyRecord()
        rec.first = nil
        XCTAssertNil(try JSONDecoder().decode(DailyRecord.self, from: JSONEncoder().encode(rec)).first)

        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(GameEngine.newRun(seed: 9, lv: 0, mode: .free))) as? [String: Any])
        json.removeValue(forKey: "duel")
        let old = try JSONDecoder().decode(RunState.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertNil(old.duel)
        XCTAssertEqual(old.seed, 9)
    }

    func testARunStartedBefore23FinishesWithoutAChallenge() async {
        let store = SaveStore(url: nil)
        var r = GameEngine.newRun(seed: 5, lv: 0, mode: .free)
        r.duel = nil
        store.update { $0.runs.free = r; $0.mode = .free }
        let vm = makeVM(store, mode: .free)
        await playOut(vm)
        XCTAssertNil(vm.duelLink)
    }

    // MARK: Screen helpers

    func testReachIsShownOnlyWhereTheCardGetsThere() {
        let store = SaveStore(url: nil)
        var r = GameEngine.newRun(seed: 5, lv: 0, mode: .free)
        r.value = GameEngine.target(r) - 1
        store.update { $0.runs.free = r; $0.mode = .free }
        let vm = makeVM(store, mode: .free)
        let goal = GameEngine.target(vm.run), bonus = GameEngine.stretch(vm.run)
        for f in vm.faces {
            let to = f.preview
            XCTAssertEqual(f.reach, to >= bonus ? .bonus : to >= goal ? .clear : nil)
        }
        XCTAssertNil(makeVM(mode: .free).faces.first?.reach, "far from the target at the start")
    }

    func testATapSkipsTheResultAndADoubleTapDoesNothingElse() async throws {
        let vm = makeVM(mode: .free, sleeper: { try? await Task.sleep(for: .seconds($0)) })
        vm.pick(0)
        for _ in 0..<300 where vm.reveal == nil { try await Task.sleep(for: .milliseconds(10)) }
        XCTAssertNotNil(vm.reveal)
        try await Task.sleep(for: .milliseconds(300))
        try XCTSkipIf(vm.reveal == nil, "the computer is too slow: the result is already gone")
        vm.skipWait()
        await vm.waitUntilSettled()
        XCTAssertNil(vm.reveal)
        let before = vm.run
        vm.pick(0)
        vm.bank()
        vm.useItem(.roll)
        XCTAssertNil(vm.pickedIndex)
        XCTAssertEqual(vm.run, before)
        try await Task.sleep(for: .milliseconds(400))
        vm.pick(0)
        XCTAssertEqual(vm.pickedIndex, 0)
    }

    func testTheCrushBossSaysThatTheScoreWasHalved() async {
        var hooks = DebugHooks()
        hooks.stage = 6; hooks.value = 40; hooks.boomPair = true; hooks.shield = 0
        let vm = GameViewModel(store: SaveStore(url: nil), launchSeed: 20261116, hooks: hooks, sleeper: { _ in await Task.yield() },
                               reduceMotion: { false }, feedbackEnabled: false, randomSeed: { 777 }, today: { 20261116 }, defaultMode: .free)
        vm.pick(0)
        for _ in 0..<200 where vm.toast?.text.contains("分數減半") != true { await Task.yield() }
        XCTAssertEqual(vm.toast?.text.contains("分數減半"), true, vm.toast?.text ?? "no toast")
        await vm.waitUntilSettled()
        XCTAssertEqual(vm.run.value, 20)
    }

    func testTheWidgetKnowsTodayAndTheStreak() {
        let g = DailyGlance(lastPlayed: 20261115, streak: 4, cleared: 3)
        XCTAssertEqual(g.state(on: 20261115, yesterday: 20261114).played, true)
        XCTAssertEqual(g.state(on: 20261116, yesterday: 20261115).played, false)
        XCTAssertEqual(g.state(on: 20261116, yesterday: 20261115).streak, 4, "still alive until midnight")
        XCTAssertEqual(g.state(on: 20261117, yesterday: 20261116).streak, 0, "a missed day")
    }

    /// Russian blessing names need two rows; placed in a narrower width than measured, they took a third one under the cards.
    @MainActor func testWrapLayoutPlacesItsRowsAsMeasured() {
        final class Box { var frames: [CGRect] = [] }
        let box = Box()
        let host = UIHostingController(rootView: WrapLayout(spacing: 5) {
            ForEach(0..<3, id: \.self) { i in
                Color.red.frame(width: [128.37, 117.41, 121.29][i], height: 24)
                    .background(GeometryReader { g in Color.clear.onAppear { box.frames.append(g.frame(in: .global)) } })
            }
        }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading).ignoresSafeArea())
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 361, height: 300))
        window.rootViewController = host
        window.isHidden = false
        host.view.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        XCTAssertEqual(box.frames.count, 3)
        XCTAssertEqual(Set(box.frames.map { $0.minY.rounded() }).count, 2, "\(box.frames)")
    }
}
