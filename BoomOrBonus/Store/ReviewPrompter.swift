//
//  ReviewPrompter.swift
//  BoomOrBonus
//
//  The App Store review ask, kept rare on purpose: after a run that felt good (all six stages cleared, a high
//  直覺力, or a new best total), never in the first two runs, and at most once every 120 days (iOS shows it three
//  times a year at most). The game screen asks a few seconds into the result sheet, never right after an ad and never
//  over the share sheet; only then the date is recorded. iOS may still show nothing.
//  The date lives in UserDefaults: it is about asking, not about the save.
//

import Foundation

enum ReviewPrompter {
    private static let lastAskKey = "review.lastAsk"

    static let runsNeeded = 3
    static let gutNeeded = 80
    static let minInterval: TimeInterval = 120 * 24 * 60 * 60

    /// The result is read first.
    static let delay: Duration = .seconds(3)

    static func isGoodMoment(runs: Int, won: Bool, gut: Int?, newBest: Bool, lastAsk: Date?, now: Date) -> Bool {
        guard runs >= runsNeeded, won || newBest || (gut ?? 0) >= gutNeeded else { return false }
        return lastAsk.map { now.timeIntervalSince($0) >= minInterval } ?? true
    }

    static func shouldAsk(runs: Int, won: Bool, gut: Int?, newBest: Bool, now: Date = Date()) -> Bool {
        isGoodMoment(runs: runs, won: won, gut: gut, newBest: newBest,
                     lastAsk: UserDefaults.standard.object(forKey: lastAskKey) as? Date, now: now)
    }

    /// The system was asked to show the prompt.
    static func noteAsked(now: Date = Date()) { UserDefaults.standard.set(now, forKey: lastAskKey) }
}
