//
//  GutTests.swift
//  BoomOrBonusTests
//
//  直覺力: the math, which picks and runs are rated, the history, and the features around it
//  (play streak, reminder plan, skins, review moment).
//

import XCTest
@testable import BoomOrBonus

@MainActor
final class GutTests: XCTestCase {
    private let d1 = 20261116

    private func picks(_ n: Int, p: Double, booms: Int, bold: Bool? = nil) -> [GutPick] {
        (0..<n).map { GutPick(p: p, boom: $0 < booms, bold: bold) }
    }

    private func makeVM(_ s: SaveStore, seed: UInt32? = nil, mode: Mode = .free, hooks: DebugHooks = DebugHooks(),
                        ads: AdServices = .none) -> GameViewModel {
        GameViewModel(store: s, launchSeed: seed, hooks: hooks, sleeper: { _ in await Task.yield() },
                      reduceMotion: { false }, feedbackEnabled: false, randomSeed: { 777 },
                      today: { 20261116 }, defaultMode: mode, ads: ads)
    }

    // MARK: Math

    func testDistributionMatchesTheBinomialAndSumsToOne() {
        let d = Gut.distribution([0.5, 0.5, 0.5, 0.5])
        for (a, b) in zip(d, [1, 4, 6, 4, 1].map { Double($0) / 16 }) { XCTAssertEqual(a, b, accuracy: 1e-12) }
        XCTAssertEqual(Gut.distribution([0.1, 0.25, 0.42, 0.6, 0, 1]).reduce(0, +), 1, accuracy: 1e-12)
    }

    func testScoreIsTheShareOfPlayersWhoWouldHaveDrawnWorse() throws {
        // 5 cards at 50%, no boom: P(X > 0) = 31/32, half of P(X = 0) = 1/64 -> 98.4.
        let lucky = try XCTUnwrap(Gut.read(picks(5, p: 0.5, booms: 0)))
        XCTAssertEqual(lucky.score, 98)
        XCTAssertEqual(lucky.expected, 2.5, accuracy: 1e-12)
        let unlucky = try XCTUnwrap(Gut.read(picks(5, p: 0.5, booms: 5)))
        XCTAssertEqual(unlucky.score, 2)
        XCTAssertEqual(try XCTUnwrap(Gut.read(picks(8, p: 0.5, booms: 4))).score, 50, "exactly as predicted is average")
    }

    /// Being bold or careful must not move the score by itself: the average over all outcomes is 50 for any odds.
    func testTheScoreIsFairForEveryStyle() {
        for p in [0.1, 0.25, 0.42, 0.6] {
            let d = Gut.distribution(Array(repeating: p, count: 20))
            let mean = (0...20).reduce(0.0) { $0 + d[$1] * Double(Gut.read(picks(20, p: p, booms: $1))!.score) }
            XCTAssertEqual(mean, 50, accuracy: 0.6, "p = \(p)")
        }
    }

    func testTooFewPicksAreNotRatedAndExtremesStayInRange() {
        XCTAssertNil(Gut.read(picks(Gut.minimumPicks - 1, p: 0.5, booms: 0)))
        XCTAssertEqual(Gut.read(picks(200, p: 0.6, booms: 0))?.score, 99)
        XCTAssertEqual(Gut.read(picks(200, p: 0.1, booms: 200))?.score, 1)
        XCTAssertEqual(Gut.read(picks(10, p: 0, booms: 0))?.score, 50, "cards that cannot explode say nothing")
    }

    func testStyleComesFromTheChoicesWhereBothCardsWereVisible() {
        XCTAssertEqual(Gut.style(picks(6, p: 0.5, booms: 0, bold: true)), .bold)
        XCTAssertEqual(Gut.style(picks(6, p: 0.5, booms: 0, bold: false)), .careful)
        XCTAssertEqual(Gut.style(picks(6, p: 0.5, booms: 0)), .balanced)
        XCTAssertEqual(Set(GutType.all.map(\.name)).count, 9)
    }

    // MARK: Which picks and runs count

    func testAPickIsRatedWithItsPrintedOdds() async {
        let vm = makeVM(SaveStore(url: nil))
        let pair = vm.run.pair
        vm.pick(0)
        await vm.waitUntilSettled()
        XCTAssertEqual(vm.run.gut, [GutPick(p: pair[0].p, boom: pair[0].boom, bold: pair[0].danger > pair[1].danger)])
    }

    func testAPeekedPickIsNotRated() async {
        let vm = makeVM(SaveStore(url: nil))
        vm.useItem(.peek)
        vm.pick(0)
        await vm.waitUntilSettled()
        XCTAssertEqual(vm.run.gut, [])
        vm.pick(0)
        await vm.waitUntilSettled()
        XCTAssertEqual(vm.run.gut?.count, 1, "the next one is a guess again")
    }

    func testAShieldedBombStillCountsAsABomb() async {
        var h = DebugHooks(); h.boomPair = true; h.shield = 1
        let vm = makeVM(SaveStore(url: nil), seed: 1, hooks: h)
        vm.pick(0)
        await vm.waitUntilSettled()
        XCTAssertEqual(vm.run.gut?.first?.boom, true)
        XCTAssertEqual(vm.run.shield, 0)
    }

    func testOnlyAnUnseenDeckIsRated() {
        var h = DebugHooks(); h.fail = true; h.gut = "high"
        let s = SaveStore(url: nil)
        let vm = makeVM(s, seed: 1, hooks: h)
        XCTAssertEqual(s.data.gut.count, 1)
        vm.retrySameDeck()
        XCTAssertNil(vm.run.gut, "same deck again")

        let other = makeVM(SaveStore(url: nil), seed: 1, hooks: h)
        other.startNewRun()
        XCTAssertEqual(other.run.gut, [], "a new deck")

        let daily = makeVM(SaveStore(url: nil), mode: .daily)
        XCTAssertEqual(daily.run.gut, [])
        daily.abandon()
        XCTAssertEqual(daily.run.attempt, 2)
        XCTAssertNil(daily.run.gut, "a daily retry is memory, not intuition")
    }

    func testAnAbandonedRunLeavesNoEntry() {
        var h = DebugHooks(); h.gut = "low"; h.picks = 3
        let s = SaveStore(url: nil)
        makeVM(s, seed: 1, hooks: h).abandon()
        XCTAssertEqual(s.data.stats.runs, 1)
        XCTAssertEqual(s.data.gut, [])
    }

    func testEndlessNeverChangesTheReadingOfTheClearedRun() async throws {
        var h = DebugHooks(); h.stage = 6; h.shop = true; h.gut = "high"
        let s = SaveStore(url: nil)
        let vm = makeVM(s, seed: 1, hooks: h)
        XCTAssertEqual(s.data.gut.count, 1)
        let cleared = try XCTUnwrap(s.data.gut.first?.score)
        XCTAssertGreaterThanOrEqual(cleared, 90)
        let rated = vm.run.gut
        XCTAssertTrue(Skin.sakura.isEarned(stats: s.data.stats, daily: s.data.daily, gut: s.data.gut))
        vm.startEndless()
        vm.nextStage()
        while vm.sheet == nil {
            vm.pick(0)
            await vm.waitUntilSettled()
        }
        if vm.sheet == .fail { vm.endRun() }
        XCTAssertEqual(s.data.gut.count, 1)
        XCTAssertEqual(s.data.gut.first?.score, cleared)
        XCTAssertEqual(vm.run.gut, rated)
        XCTAssertTrue(Skin.sakura.isEarned(stats: s.data.stats, daily: s.data.daily, gut: s.data.gut), "the theme opened by the cleared run stays open")
    }

    func testTheFirstReadingIsNotARecordAndAHigherOneIs() {
        var h = DebugHooks(); h.fail = true; h.gut = "high"
        let s = SaveStore(url: nil)
        XCTAssertFalse(makeVM(s, seed: 1, hooks: h).gutIsBest)
        s.update { $0.gut = [GutEntry(id: 1, day: 1, score: 40, daily: false)] }
        XCTAssertTrue(makeVM(s, seed: 1, hooks: h).gutIsBest)
    }

    func testShareTextCarriesTheReading() throws {
        var h = DebugHooks(); h.fail = true; h.gut = "high"
        let vm = makeVM(SaveStore(url: nil), seed: 1, hooks: h)
        let reading = try XCTUnwrap(vm.run.gut.flatMap(Gut.read))
        XCTAssertTrue(ShareText.make(vm.run).contains("\n直覺力 \(reading.score) · 天選勝負師\n\n換你試試，不用下載：\nhttps://changch223.github.io/intuition/zh-Hant/?s=share"))
        XCTAssertEqual(ShareCard.render(vm.run, skin: .cobalt)?.cgImage?.width, 1080)
    }

    func testTrimmingTheHistoryKeepsTheBest() {
        let top = GutEntry(id: 1, day: 1, score: 99, daily: false)
        let log = [top] + (2...(GutHistory.limit + 50)).map { GutEntry(id: $0, day: 1, score: 40, daily: false) }
        let t = GutHistory.trimmed(log)
        XCTAssertEqual(t.count, GutHistory.limit)
        XCTAssertEqual(t.first, top)
        XCTAssertEqual(t.last, log.last)
        XCTAssertEqual(GutHistory.trimmed(Array(log.prefix(10))).count, 10)
    }

    // MARK: Saves

    func testOldSavesAndOldRunsDecode() throws {
        let old = try JSONDecoder().decode(SaveData.self, from: Data(#"{"unlock":2}"#.utf8))
        XCTAssertEqual(old.gut, [])

        // A run saved by 2.0 has neither key: it must restore, unrated.
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(GameEngine.newRun(seed: 9))) as? [String: Any])
        json["gut"] = nil
        json["gutEntry"] = nil
        let run = try JSONDecoder().decode(RunState.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertNil(run.gut)
        XCTAssertEqual(run.seed, 9)
    }

    // MARK: First launch

    func testTheAppStartsNewPlayersInFreePlay() {
        XCTAssertEqual(makeVM(SaveStore(url: nil)).run.lv, 0)
        XCTAssertEqual(GameViewModel.live.mode, .free)
    }

    // MARK: Daily habit

    private func played(_ tries: Int, won: Bool = false) -> DailyRecord {
        var r = DailyRecord(); r.tries = tries; r.win = won; return r
    }

    func testPlayStreakCountsPlayedDaysAndSurvivesUntilTomorrow() {
        let log = [20261114: played(1), 20261115: played(2, won: true), 20261116: played(1)]
        XCTAssertEqual(DailyStats.playStreak(log, today: 20261116), 3)
        XCTAssertEqual(DailyStats.playStreak(log, today: 20261117), 3, "not played yet today")
        XCTAssertEqual(DailyStats.playStreak(log, today: 20261118), 0)
        XCTAssertEqual(DailyStats.playStreak([:], today: 20261116), 0)
    }

    func testReminderPlanSkipsAPlayedDayAndAPastHour() throws {
        let cal = DayKey.gregorian()
        let noon = try XCTUnwrap(cal.date(from: DateComponents(year: 2026, month: 11, day: 16, hour: 12)))
        let late = try XCTUnwrap(cal.date(from: DateComponents(year: 2026, month: 11, day: 16, hour: 21)))
        XCTAssertEqual(DailyReminder.plan(now: noon, playedToday: false).map { DayKey.from($0) }.first, 20261116)
        XCTAssertEqual(DailyReminder.plan(now: noon, playedToday: false).count, 7)
        XCTAssertEqual(DailyReminder.plan(now: noon, playedToday: true).map { DayKey.from($0) }.first, 20261117)
        XCTAssertEqual(DailyReminder.plan(now: late, playedToday: false).count, 6)
        XCTAssertTrue(DailyReminder.plan(now: noon, playedToday: false).allSatisfy { cal.component(.hour, from: $0) == 20 })
    }

    func testReminderPromisesTheStreakOnlyWhileItIsAlive() throws {
        let cal = DayKey.gregorian()
        func at(_ h: Int) throws -> Date { try XCTUnwrap(cal.date(from: DateComponents(year: 2026, month: 11, day: 16, hour: h))) }
        func keeps(_ h: Int, _ played: Bool) throws -> Bool {
            let now = try at(h)
            let first = try XCTUnwrap(DailyReminder.plan(now: now, playedToday: played).first)
            return DailyReminder.keepsStreak(first: first, now: now, playedToday: played)
        }
        XCTAssertTrue(try keeps(12, false))
        XCTAssertTrue(try keeps(21, true))
        XCTAssertFalse(try keeps(21, false), "by tomorrow evening it is gone")
    }

    func testAnAbandonedDailyCountsAsPlayed() {
        let vm = makeVM(SaveStore(url: nil), mode: .daily)
        XCTAssertFalse(vm.playedToday)
        vm.abandon()
        XCTAssertTrue(vm.playedToday)
    }

    // MARK: Skins

    func testSkinsAreEarnedByPlaying() {
        var stats = Stats()
        func open(_ s: Skin, daily: [Int: DailyRecord] = [:], gut: [GutEntry] = []) -> Bool { s.isEarned(stats: stats, daily: daily, gut: gut) }
        XCTAssertEqual(Skin.allCases.filter { open($0) }, [.cobalt])
        XCTAssertTrue(open(.sunset, daily: [1: played(1), 2: played(1), 3: played(1)]))
        XCTAssertTrue(open(.sakura, gut: [GutEntry(id: 1, day: 1, score: 90, daily: true)]))
        XCTAssertFalse(open(.sakura, gut: [GutEntry(id: 1, day: 1, score: 89, daily: true)]))
        stats.clears = 1
        stats.raise(.streak, to: 10, day: 1)
        XCTAssertTrue(open(.forest))
        XCTAssertTrue(open(.midnight))
    }

    func testThreeRewardedAdsOpenASkinAndPutItOn() {
        let store = SkinStore(defaults: nil)
        for n in 1...3 { store.countAd(for: .sakura); XCTAssertEqual(store.views(.sakura), n) }
        XCTAssertTrue(store.openedByAds(.sakura))
        XCTAssertFalse(store.openedByAds(.forest))
        store.countAd(for: .sakura)
        XCTAssertEqual(store.views(.sakura), 3)
    }

    func testALockedSkinCannotBeChosen() {
        let vm = makeVM(SaveStore(url: nil))
        vm.openRules()
        vm.openThemes()
        XCTAssertEqual(vm.sheet, .themes)
        vm.chooseSkin(.midnight)
        XCTAssertEqual(vm.skin, .cobalt)
        vm.closeThemes()
        XCTAssertNil(vm.sheet)
        XCTAssertTrue(vm.canInteract)
    }

    /// Rewarded ads for a skin: only a watched one counts, once, and nothing leaves the game locked.
    func testAdsForASkinCountOnlyWhenWatched() {
        let ad = FakeRewarded(ready: true)
        let vm = makeVM(SaveStore(url: nil), ads: AdServices(rewarded: ad))
        let skin = Skin.forest, before = SkinStore.shared.views(skin)
        vm.watchAdForSkin(skin)
        XCTAssertEqual(ad.shown, 0, "only from the themes sheet")
        vm.openRules()
        vm.openThemes()

        for outcome in [RewardedOutcome.dismissed, .failed] {
            ad.isReady = true
            vm.watchAdForSkin(skin)
            XCTAssertTrue(vm.adPlaying)
            vm.watchAdForSkin(skin)
            vm.closeThemes()
            XCTAssertEqual(vm.sheet, .themes, "blocked while the ad is up")
            ad.finish(outcome)
            XCTAssertFalse(vm.adPlaying)
            XCTAssertEqual(SkinStore.shared.views(skin), before)
        }
        XCTAssertEqual(ad.shown, 2, "the second tap did nothing")

        // The watchdog gave up, the player left the sheet, and then the ad was watched after all.
        vm.closeThemes()
        ad.finishLate(.rewarded)
        XCTAssertEqual(SkinStore.shared.views(skin), before + 1)
        XCTAssertNil(vm.sheet)
        XCTAssertTrue(vm.canInteract)
        ad.isReady = true
        vm.watchAdForSkin(skin)
        XCTAssertEqual(ad.shown, 2, "not without the sheet")
    }

    // MARK: Review

    func testReviewIsAskedAfterAGoodRunOnlyAndRarely() {
        let now = Date()
        func ok(_ runs: Int, _ won: Bool, _ gut: Int?, best: Bool = false, _ last: Date? = nil) -> Bool {
            ReviewPrompter.isGoodMoment(runs: runs, won: won, gut: gut, newBest: best, lastAsk: last, now: now)
        }
        XCTAssertTrue(ok(3, true, nil))
        XCTAssertTrue(ok(3, false, 80))
        XCTAssertFalse(ok(3, false, 79))
        XCTAssertTrue(ok(3, false, nil, best: true), "a new best total, also on a replayed deck")
        XCTAssertFalse(ok(2, true, 99, best: true), "not in the first two runs")
        XCTAssertFalse(ok(9, true, 99, now.addingTimeInterval(-119 * 86400)))
        XCTAssertTrue(ok(9, true, 99, now.addingTimeInterval(-120 * 86400)))
    }
}
