//
//  DailyReminder.swift
//  BoomOrBonus
//
//  One local notification a day, only after the player asked for it. The next seven evenings are scheduled one by
//  one (not as a repeating trigger), so a day that was already played stays silent, and a player who stops opening
//  the app stops hearing from it after a week.
//

import Foundation
import Observation
import UserNotifications

@MainActor
@Observable
final class DailyReminder {
    static let shared = DailyReminder()

    static let hour = 20
    static let days = 7
    private static let key = "reminder.on"
    private static let prefix = "daily."

    private(set) var isOn = UserDefaults.standard.bool(forKey: DailyReminder.key)

    /// The evenings to notify: `days` days from today, without today when it was played or its hour has passed.
    nonisolated static func plan(now: Date, playedToday: Bool, calendar: Calendar = DayKey.gregorian()) -> [Date] {
        (0..<days).compactMap { n -> Date? in
            guard let day = calendar.date(byAdding: .day, value: n, to: now),
                  let at = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) else { return nil }
            if n == 0 && (playedToday || at <= now) { return nil }
            return at
        }
    }

    /// Whether the streak is still alive when the first planned reminder fires: it is for today, or for tomorrow with
    /// today already played. (Today unplayed and past the hour: by tomorrow evening the streak is gone.)
    nonisolated static func keepsStreak(first: Date, now: Date, playedToday: Bool, calendar: Calendar = DayKey.gregorian()) -> Bool {
        playedToday || calendar.isDate(first, inSameDayAs: now)
    }

    /// Asks for permission and schedules. False when the player (or the system settings) said no.
    func turnOn(playedToday: Bool, streak: Int) async -> Bool {
        let granted = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
        guard granted else { return false }
        set(true)
        refresh(playedToday: playedToday, streak: streak)
        return true
    }

    func turnOff() {
        set(false)
        clear()
    }

    /// Re-plans the week: on launch, on coming back, and as soon as the day counts as played.
    func refresh(playedToday: Bool, streak: Int) {
        guard isOn else { return }
        clear()
        let now = Date()
        for (i, date) in Self.plan(now: now, playedToday: playedToday).enumerated() {
            let content = UNMutableNotificationContent()
            content.title = String(localized: "今天的牌準備好了")
            // The streak is only still alive for the next reminder; later ones cannot promise it.
            content.body = i == 0 && streak >= 2 && Self.keepsStreak(first: date, now: now, playedToday: playedToday)
                ? String(localized: "你已經連續挑戰 \(streak) 天，別在今天斷掉。")
                : String(localized: "全世界同一副牌。你今天的直覺準不準？")
            content.sound = .default
            let parts = DayKey.gregorian().dateComponents([.year, .month, .day, .hour, .minute], from: date)
            UNUserNotificationCenter.current().add(UNNotificationRequest(
                identifier: Self.prefix + "\(i)", content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
        }
    }

    private func clear() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: (0..<Self.days).map { Self.prefix + "\($0)" })
    }

    private func set(_ on: Bool) {
        isOn = on
        UserDefaults.standard.set(on, forKey: Self.key)
    }
}
