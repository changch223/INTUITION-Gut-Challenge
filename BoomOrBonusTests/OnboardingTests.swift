//
//  OnboardingTests.swift
//  BoomOrBonusTests
//
//  Phase 5: the first-launch onboarding (02 §7) and the rules sheet plumbing in the view model.
//

import XCTest
@testable import BoomOrBonus

@MainActor
final class OnboardingTests: XCTestCase {

    private let instant: GameViewModel.Sleeper = { _ in await Task.yield() }
    private var tempURLs: [URL] = []

    override func tearDown() {
        for u in tempURLs { try? FileManager.default.removeItem(at: u) }
        tempURLs = []
        super.tearDown()
    }

    private func tempURL() -> URL {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("save-\(UUID().uuidString).json")
        tempURLs.append(u)
        return u
    }

    private func makeVM(_ store: SaveStore, seed: UInt32? = nil, hooks: DebugHooks = DebugHooks(),
                        showsOnboarding: Bool = true) -> GameViewModel {
        GameViewModel(store: store, launchSeed: seed, hooks: hooks, sleeper: instant,
                      reduceMotion: { false }, feedbackEnabled: false, randomSeed: { 777 },
                      today: { 20261116 }, defaultMode: .daily, showsOnboarding: showsOnboarding)
    }

    func testStepsMatchTheSpec() {
        XCTAssertEqual(CoachStep.all.map(\.target), [.cards, .score, .bank])
        XCTAssertEqual(CoachStep.all.count, 3, "short on purpose: the first card should be seconds away")
    }

    /// 2.3: the first launch is the game itself. No tour in front of it; one line beside the face says what to do.
    func testFirstLaunchIsPlayableAtOnce() {
        let vm = makeVM(SaveStore(url: nil))
        XCTAssertNil(vm.coachStep)
        XCTAssertTrue(vm.novice)
        XCTAssertTrue(vm.canInteract)
        XCTAssertFalse(vm.say.isEmpty)
        XCTAssertNil(vm.toast, "nothing on top of the first cards")
        vm.pick(0)
        XCTAssertEqual(vm.pickedIndex, 0)
    }

    func testClearingTheFirstStageEndsTheNoviceLinesForGood() async {
        let url = tempURL()
        let store = SaveStore(url: url)
        let vm = makeVM(store)
        for _ in 0..<400 where vm.novice {
            if GameEngine.canClear(vm.run) { vm.bank() } else { vm.pick(0) }
            await vm.waitUntilSettled()
            if vm.sheet == .fail { vm.endRun() }
            if vm.sheet == .result { vm.retrySameDeck() }
        }
        XCTAssertFalse(vm.novice)
        XCTAssertTrue(SaveStore(url: url).data.onboardingDone, "written to disk")
        XCTAssertFalse(makeVM(SaveStore(url: url)).novice, "the next launch")
    }

    func testSwitchingModesShowsTheWholeScreen() {
        let vm = makeVM(SaveStore(url: nil))
        XCTAssertTrue(vm.novice)
        vm.switchMode(vm.run.mode == .daily ? .free : .daily)
        XCTAssertFalse(vm.novice)
    }

    /// The tour is opened from the rules sheet.
    private func openTour(_ vm: GameViewModel) {
        vm.openRules()
        vm.replayOnboarding()
        XCTAssertEqual(vm.coachStep, 0)
    }

    func testTheTourBlocksTheGameAndWalksAllSteps() {
        let vm = makeVM(SaveStore(url: nil), showsOnboarding: false)
        openTour(vm)
        XCTAssertFalse(vm.canInteract, "taps cannot reach the cards, items or bank")
        XCTAssertFalse(vm.canSwitchMode)
        vm.pick(0)
        XCTAssertNil(vm.pickedIndex)
        XCTAssertFalse(vm.isLocked)
        vm.openRules()
        XCTAssertNil(vm.sheet)
        for step in 1..<CoachStep.all.count {
            vm.nextCoach()
            XCTAssertEqual(vm.coachStep, step)
        }
        vm.nextCoach()
        XCTAssertNil(vm.coachStep)
        XCTAssertTrue(vm.canInteract)
    }

    func testSkipFinishesAndIsSaved() {
        let url = tempURL()
        let vm = makeVM(SaveStore(url: url))
        openTour(vm)
        vm.skipCoach()
        XCTAssertNil(vm.coachStep)
        XCTAssertTrue(SaveStore(url: url).data.onboardingDone)
    }

    func testAnExistingSaveWithOnboardingDoneNeverShowsIt() {
        var data = SaveData()
        data.onboardingDone = true
        let url = tempURL()
        try? JSONEncoder().encode(data).write(to: url)
        XCTAssertFalse(makeVM(SaveStore(url: url)).novice)
    }

    func testOldSavesWithoutTheFlagCountAsNotDone() throws {
        let url = tempURL()
        try Data("{}".utf8).write(to: url)
        let store = SaveStore(url: url)
        XCTAssertFalse(store.data.onboardingDone)
        XCTAssertTrue(makeVM(store).novice)
    }

    func testReplayFromTheRulesPanelStartsAtStepOneAndCloses() {
        let store = SaveStore(url: nil)
        let vm = makeVM(store)
        vm.openRules()
        XCTAssertEqual(vm.sheet, .rules)
        vm.replayOnboarding()
        XCTAssertNil(vm.sheet, "the panel closes")
        XCTAssertEqual(vm.coachStep, 0)
        vm.nextCoach()
        vm.skipCoach()
        XCTAssertNil(vm.coachStep)
        XCTAssertTrue(store.data.onboardingDone)
    }

    func testReplayOnlyFromTheRulesPanel() {
        let vm = makeVM(SaveStore(url: nil))
        vm.skipCoach()
        vm.replayOnboarding()
        XCTAssertNil(vm.coachStep)
    }

    func testQaSeedLaunchSkipsOnboardingUnlessAsked() {
        let plain = makeVM(SaveStore(url: nil), seed: 20261116)
        XCTAssertFalse(plain.novice)
        XCTAssertTrue(plain.canInteract)

        var hooks = DebugHooks()
        hooks.onboarding = true
        let store = SaveStore(url: nil)
        let asked = makeVM(store, seed: 20261116, hooks: hooks, showsOnboarding: false)
        XCTAssertTrue(asked.novice)
        XCTAssertFalse(store.data.onboardingDone)
    }

    func testDefaultViewModelDoesNotShowOnboarding() {
        // Tests and previews build a view model without the app's `showsOnboarding`.
        XCTAssertFalse(makeVM(SaveStore(url: nil), showsOnboarding: false).novice)
    }

    func testNoOnboardingOverARestoredShop() {
        // A save that was in the shop: the sheet comes first, the onboarding does not cover it.
        let store = SaveStore(url: nil)
        var r = GameEngine.newRun(seed: 5, lv: 0, mode: .free)
        r.value = GameEngine.target(r)
        r.picks = 3
        GameEngine.clearStage(&r)
        store.update { $0.runs.free = r; $0.mode = .free }
        let vm = makeVM(store)
        XCTAssertEqual(vm.sheet, .shop)
        XCTAssertFalse(vm.novice)
    }

    func testQuestionMarkOpensTheRulesPanelAndAbandonWorksThere() {
        let vm = makeVM(SaveStore(url: nil), showsOnboarding: false)
        vm.openRules()
        XCTAssertEqual(vm.sheet, .rules)
        vm.closeRules()
        XCTAssertNil(vm.sheet)

        vm.openRules()
        let attempt = vm.run.attempt
        vm.abandon()
        XCTAssertNil(vm.sheet)
        XCTAssertEqual(vm.run.attempt, attempt + 1, "daily: abandon counts one attempt")
    }

    func testRulesPanelLevelButtonOpensTheDifficultySheet() {
        let vm = makeVM(SaveStore(url: nil), showsOnboarding: false)
        vm.openRules()
        vm.openDifficulty()
        XCTAssertEqual(vm.sheet, .difficulty)
    }

    func testItemsAreBlockedWhileTheOnboardingShows() {
        let vm = makeVM(SaveStore(url: nil), showsOnboarding: false)
        openTour(vm)
        let before = vm.run
        vm.useItem(.roll)
        vm.useItem(.peek)
        vm.useItem(.shield)
        XCTAssertEqual(vm.run, before)
        XCTAssertNil(vm.toast, "no shield hint under the scrim")
    }

    func testDebugHookParsesOnboarding() {
        #if DEBUG
        XCTAssertTrue(DebugHooks.parse(arguments: ["-seed", "1", "-onboarding"]).onboarding)
        XCTAssertFalse(DebugHooks.parse(arguments: ["-seed", "1"]).onboarding)
        #endif
    }
}
