//
//  DailyGlance.swift
//  Shared by the app and the widget
//
//  The few numbers the widget shows. The app writes them after every change; the widget only reads.
//

import Foundation

struct DailyGlance: Codable, Equatable {
    /// YYYYMMDD of the last day with a daily attempt (0 = never).
    var lastPlayed = 0
    /// Consecutive days with an attempt, ending on `lastPlayed`.
    var streak = 0
    /// Stages cleared on the first attempt of `lastPlayed`.
    var cleared = 0

    static let group = "group.CHIA.BoomOrBonus"
    private static let key = "dailyGlance"

    static func load(_ defaults: UserDefaults? = UserDefaults(suiteName: group)) -> DailyGlance {
        defaults?.data(forKey: key).flatMap { try? JSONDecoder().decode(DailyGlance.self, from: $0) } ?? DailyGlance()
    }

    func save(_ defaults: UserDefaults? = UserDefaults(suiteName: group)) {
        defaults?.set(try? JSONEncoder().encode(self), forKey: Self.key)
    }

    /// What is true on `day`: a streak survives today (not played yet) but not a missed day.
    func state(on day: Int, yesterday: Int) -> (played: Bool, streak: Int) {
        if lastPlayed == day { return (true, streak) }
        return (false, lastPlayed == yesterday ? streak : 0)
    }
}
