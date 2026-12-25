//
//  GameCenter.swift
//  BoomOrBonus
//
//  The daily leaderboard: the score of the day's first attempt. Nothing asks for Game Center at launch; the player
//  opens the leaderboard once, and from then on the first attempts are sent quietly.
//

import GameKit
import UIKit

@MainActor
final class GameCenter: NSObject, GKGameCenterControllerDelegate {
    static let shared = GameCenter()
    static let board = "intuition.daily.first"
    private static let key = "gamecenter.on"

    /// A score belongs to its day: the board starts again every day.
    private var pending: (score: Int, day: Int)?
    private var opening = false
    private var handlerSet = false

    /// Launch: only for players who have opened the leaderboard before.
    func resume() {
        guard !AdConfig.suppressed, UserDefaults.standard.bool(forKey: Self.key) else { return }
        authenticate()
    }

    /// Today's first attempt ended with `total`.
    func submit(_ total: Int) {
        guard !AdConfig.suppressed, total > 0 else { return }
        pending = (total, DayKey.today())
        flush()
    }

    /// The leaderboard button. Signs in first when needed. `today` is today's first score, if there is one.
    func open(today: Int?) {
        if let today, today > 0 { pending = (today, DayKey.today()) }
        opening = true
        if GKLocalPlayer.local.isAuthenticated { ready() } else { authenticate() }
    }

    private func authenticate() {
        if handlerSet {
            // The system shows its sign-in once per launch; after a "no" the Game Center app is the way back in.
            if opening { opening = false; show(GKGameCenterViewController(state: .default)) }
            return
        }
        handlerSet = true
        GKLocalPlayer.local.authenticateHandler = { [weak self] controller, error in
            Task { @MainActor in
                guard let self else { return }
                if let controller {
                    if self.opening { UIApplication.topViewController?.present(controller, animated: true) }
                } else if GKLocalPlayer.local.isAuthenticated {
                    self.ready()
                } else {
                    if let error { debugLog("Game Center: \(error.localizedDescription)") }
                    self.opening = false
                }
            }
        }
    }

    private func ready() {
        UserDefaults.standard.set(true, forKey: Self.key)
        flush()
        guard opening else { return }
        opening = false
        show(GKGameCenterViewController(leaderboardID: Self.board, playerScope: .friendsOnly, timeScope: .today))
    }

    private func flush() {
        guard GKLocalPlayer.local.isAuthenticated, let p = pending else { return }
        pending = nil
        guard p.day == DayKey.today() else { return }
        GKLeaderboard.submitScore(p.score, context: 0, player: GKLocalPlayer.local, leaderboardIDs: [Self.board]) { error in
            if let error { debugLog("Game Center: \(error.localizedDescription)") }
        }
    }

    private func show(_ controller: GKGameCenterViewController) {
        controller.gameCenterDelegate = self
        UIApplication.topViewController?.present(controller, animated: true)
    }

    nonisolated func gameCenterViewControllerDidFinish(_ controller: GKGameCenterViewController) {
        Task { @MainActor in controller.dismiss(animated: true) }
    }
}
