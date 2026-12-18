//
//  Gut.swift
//  BoomOrBonus
//
//  直覺力 (gut score): did the player's picks explode more or less often than their printed odds say?
//  Pure math, no randomness. For the cards the player chose, the number of explosions X follows a
//  Poisson-binomial distribution (independent cards, each with its own probability). The score is
//      100 * ( P(X > booms) + P(X = booms) / 2 )
//  = the share of players who would have drawn worse with exactly these picks. 50 is average by construction,
//  a risky style is not punished, and nothing is invented: the same odds are printed on every card.
//
//  Only picks made without knowing the answer count. The caller leaves out peeked cards, and a run on a deck the
//  player has already seen (a daily retry, "same deck") is not rated at all (`RunState.gut == nil`).
//

import Foundation

/// One rated pick. `boom` is what the card really was: a bomb stopped by a shield still counts as a bomb.
struct GutPick: Codable, Equatable {
    var p: Double
    var boom: Bool
    /// The more dangerous of the two cards was taken. nil when one of them was hidden by fog.
    var bold: Bool?
}

enum GutStyle: Int, Codable, CaseIterable { case careful, balanced, bold }
enum GutLuck: Int, Codable, CaseIterable { case low, mid, high }

struct GutType: Hashable {
    let style: GutStyle
    let luck: GutLuck

    static let all: [GutType] = GutStyle.allCases.flatMap { s in GutLuck.allCases.map { GutType(style: s, luck: $0) } }
}

struct GutReading: Equatable {
    let score: Int            // 1...99
    let expected: Double      // explosions the odds predicted
    let booms: Int            // explosions drawn
    let picks: Int
    let type: GutType
}

enum Gut {
    /// Fewer rated picks than this say nothing about luck.
    static let minimumPicks = 5

    static func read(_ picks: [GutPick]) -> GutReading? {
        guard picks.count >= minimumPicks else { return nil }
        let booms = picks.filter(\.boom).count
        let dist = distribution(picks.map(\.p))
        let worse = dist.dropFirst(booms + 1).reduce(0, +)
        let score = min(99, max(1, Int(Rules.jsRound(100 * (worse + dist[booms] / 2)))))
        return GutReading(score: score,
                          expected: picks.reduce(0) { $0 + $1.p },
                          booms: booms,
                          picks: picks.count,
                          type: GutType(style: style(picks), luck: luck(score)))
    }

    /// P(X = k) for k in 0...n.
    static func distribution(_ ps: [Double]) -> [Double] {
        var d = [1.0]
        for p in ps {
            var next = Array(repeating: 0.0, count: d.count + 1)
            for (k, v) in d.enumerated() {
                next[k] += v * (1 - p)
                next[k + 1] += v * p
            }
            d = next
        }
        return d
    }

    static func luck(_ score: Int) -> GutLuck { score >= 67 ? .high : (score >= 34 ? .mid : .low) }

    static func style(_ picks: [GutPick]) -> GutStyle {
        let known = picks.compactMap(\.bold)
        guard !known.isEmpty else { return .balanced }
        let share = Double(known.filter { $0 }.count) / Double(known.count)
        return share >= 0.62 ? .bold : (share <= 0.38 ? .careful : .balanced)
    }
}

/// One finished, rated run in the history (SaveData.gut).
struct GutEntry: Codable, Equatable {
    var id: Int
    var day: Int
    var score: Int
    var daily: Bool
}

enum GutHistory {
    static let limit = 200

    static func best(_ log: [GutEntry]) -> Int? { log.map(\.score).max() }

    /// The newest `limit` entries; a best score older than that stays, so 「最高」 never goes down.
    static func trimmed(_ log: [GutEntry]) -> [GutEntry] {
        guard log.count > limit, let top = best(log) else { return log }
        let recent = Array(log.suffix(limit))
        if best(recent) == top { return recent }
        return log.filter { $0.score == top }.suffix(1) + recent.dropFirst()
    }

    /// Average of the last `n` rated runs.
    static func average(_ log: [GutEntry], last n: Int = 10) -> Int? {
        let s = log.suffix(n).map(\.score)
        return s.isEmpty ? nil : Int((Double(s.reduce(0, +)) / Double(s.count)).rounded())
    }
}
