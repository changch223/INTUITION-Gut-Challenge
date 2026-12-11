//
//  ReviewPrompter.swift
//  BoomOrBonus
//
//  The App Store review ask, kept rare on purpose. The view model calls `recordClear()` once per
//  finished run that cleared all six stages (behind the same `statsCounted` once-per-run guard as
//  the stats counters), and this type decides whether that clear is a good moment to ask.
//
//  The counters live in UserDefaults, not the save: they are about asking, not about the player's
//  records. Ask only when the player has cleared at least 3 runs in total and the last ask was at
//  least 60 days ago. The system throttles on its own on top of this, so a "yes" here does not
//  guarantee the prompt appears.
//

import Foundation

enum ReviewPrompter {
    private static let clearsKey = "review.clears"
    private static let lastAskKey = "review.lastAsk"

    /// Clears needed before the first ask, and the minimum gap between asks (seconds).
    static let clearsNeeded = 3
    static let minInterval: TimeInterval = 60 * 24 * 60 * 60

    /// Counts one cleared run and returns true when this clear should show the review prompt.
    /// That moment is recorded as the last ask, whether or not the system shows anything.
    static func recordClear(now: Date = Date()) -> Bool {
        let defaults = UserDefaults.standard
        let clears = defaults.integer(forKey: clearsKey) + 1
        defaults.set(clears, forKey: clearsKey)
        guard clears >= clearsNeeded else { return false }
        if let last = defaults.object(forKey: lastAskKey) as? Date,
           now.timeIntervalSince(last) < minInterval { return false }
        defaults.set(now, forKey: lastAskKey)
        return true
    }
}
