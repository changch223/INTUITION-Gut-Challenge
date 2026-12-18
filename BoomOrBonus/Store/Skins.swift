//
//  Skins.swift
//  BoomOrBonus
//
//  Looks for the game screen: the background gradient and the mascot's colour. Purely cosmetic, so nothing here can
//  touch the odds or the daily challenge. Each one is earned by playing, by watching rewarded ads, or comes with the
//  remove-ads purchase. "Earned" is always worked out from the save; only ad views and the choice are stored.
//

import Observation
import SwiftUI

enum Skin: String, CaseIterable, Identifiable {
    case cobalt, sunset, forest, sakura, midnight

    var id: String { rawValue }

    var colors: [Color] {
        switch self {
        case .cobalt: return [Theme.bgTop, Theme.bgMid, Theme.bgBottom]
        case .sunset: return [Color(hex: 0xC2361F), Color(hex: 0x7A1B4B), Color(hex: 0x2B0E3F)]
        case .forest: return [Color(hex: 0x0E7A5F), Color(hex: 0x0A4A4A), Color(hex: 0x062431)]
        case .sakura: return [Color(hex: 0xB92F72), Color(hex: 0x741F73), Color(hex: 0x31104E)]
        case .midnight: return [Color(hex: 0x34324A), Color(hex: 0x1B1A2B), Color(hex: 0x0B0A14)]
        }
    }

    var mascot: Color {
        switch self {
        case .cobalt: return Theme.mascot
        case .sunset: return Color(hex: 0x8C6BFF)
        case .forest: return Color(hex: 0xFFB21E)
        case .sakura: return Color(hex: 0x3FD6C4)
        case .midnight: return Color(hex: 0xE9B949)
        }
    }

    /// 165deg, like the original background.
    var background: LinearGradient {
        LinearGradient(stops: [.init(color: colors[0], location: 0), .init(color: colors[1], location: 0.55),
                               .init(color: colors[2], location: 1)],
                       startPoint: UnitPoint(x: 0.37, y: 0), endPoint: UnitPoint(x: 0.63, y: 1))
    }

    var name: String {
        switch self {
        case .cobalt: return String(localized: "鈷藍")
        case .sunset: return String(localized: "晚霞")
        case .forest: return String(localized: "森林")
        case .sakura: return String(localized: "夜櫻")
        case .midnight: return String(localized: "黑金")
        }
    }

    /// How to earn it by playing.
    var goal: String {
        switch self {
        case .cobalt: return String(localized: "一開始就有")
        case .sunset: return String(localized: "玩 3 天今日挑戰")
        case .forest: return String(localized: "六關全破 1 次")
        case .sakura: return String(localized: "直覺力達到 90")
        case .midnight: return String(localized: "連中 10 次")
        }
    }

    func isEarned(stats: Stats, daily: [Int: DailyRecord], gut: [GutEntry]) -> Bool {
        switch self {
        case .cobalt: return true
        case .sunset: return daily.values.filter { $0.tries > 0 }.count >= 3
        case .forest: return stats.clears > 0
        case .sakura: return (GutHistory.best(gut) ?? 0) >= 90
        case .midnight: return (stats.value(.streak) ?? 0) >= 10
        }
    }
}

/// The chosen skin and the rewarded-ad progress, in UserDefaults (a look is not worth a save migration).
@MainActor
@Observable
final class SkinStore {
    static let shared = SkinStore(defaults: TestHost.isUnitTesting ? nil : .standard)

    /// Rewarded ads needed to open one skin.
    static let adsNeeded = 3

    private(set) var chosen: Skin
    private(set) var adViews: [String: Int]
    @ObservationIgnored private let defaults: UserDefaults?

    init(defaults: UserDefaults?) {
        self.defaults = defaults
        chosen = defaults?.string(forKey: "skin.chosen").flatMap(Skin.init(rawValue:)) ?? .cobalt
        adViews = (defaults?.dictionary(forKey: "skin.adViews") as? [String: Int]) ?? [:]
    }

    func choose(_ skin: Skin) {
        chosen = skin
        defaults?.set(skin.rawValue, forKey: "skin.chosen")
    }

    func views(_ skin: Skin) -> Int { min(Self.adsNeeded, adViews[skin.rawValue] ?? 0) }
    func openedByAds(_ skin: Skin) -> Bool { views(skin) >= Self.adsNeeded }

    func countAd(for skin: Skin) {
        adViews[skin.rawValue] = views(skin) + 1
        defaults?.set(adViews, forKey: "skin.adViews")
    }
}
