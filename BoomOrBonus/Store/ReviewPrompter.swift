//
//  ReviewPrompter.swift
//  BoomOrBonus
//
//  The App Store review ask, kept rare on purpose: after a run that felt good (all six stages cleared, or a high
//  直覺力), never in the first two runs, and at most once every 60 days. iOS throttles on top of this, so a yes here
//  does not guarantee that anything appears. The date lives in UserDefaults: it is about asking, not about the save.
//

import Foundation

enum ReviewPrompter {
    private static let lastAskKey = "review.lastAsk"

    static let runsNeeded = 3
    static let gutNeeded = 80
    static let minInterval: TimeInterval = 60 * 24 * 60 * 60

    static func isGoodMoment(runs: Int, won: Bool, gut: Int?, lastAsk: Date?, now: Date) -> Bool {
        guard runs >= runsNeeded, won || (gut ?? 0) >= gutNeeded else { return false }
        return lastAsk.map { now.timeIntervalSince($0) >= minInterval } ?? true
    }

    /// True when this run should show the prompt; that moment is recorded as the last ask.
    static func shouldAsk(runs: Int, won: Bool, gut: Int?, now: Date = Date()) -> Bool {
        let d = UserDefaults.standard
        guard isGoodMoment(runs: runs, won: won, gut: gut, lastAsk: d.object(forKey: lastAskKey) as? Date, now: now)
        else { return false }
        d.set(now, forKey: lastAskKey)
        return true
    }
}
