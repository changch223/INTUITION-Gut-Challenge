//
//  Duel.swift
//  BoomOrBonus
//
//  The friend challenge: what a first attempt leaves behind (DuelLog) and the link that carries it (DuelLink).
//  The web page (web/intuition) reads the same link and deals the same cards, so the format is versioned and
//  must not change for version 1. Foundation only.
//

import Foundation

/// 勝負の1手: the boldest pick that paid off.
struct BestPick: Codable, Equatable {
    var stage: Int
    var danger: Int
    var p: Double
    var op: CardOp
    var n: Double
    var delta: Int          // points it brought
    var to: Int             // score after it
    var hit: Bool           // it reached the target

    /// Risk first, then whether it cleared the stage, then how much of the target it was worth.
    func weight(target: Int) -> Double {
        p * 100 + (hit ? 25 : 0) + min(20, 20 * Double(delta) / Double(max(1, target)))
    }
}

/// The part of a run a friend can be measured against: the first six stages on an unseen deck, without the
/// rewarded-ad revive (the web page has none). It closes at the revive, at a failed stage and at stage six.
struct DuelLog: Codable, Equatable {
    var scores: [Int] = []          // the score each stage ended on
    var marks: [Int] = []           // 0 failed, 1 cleared, 2 bonus
    var best: BestPick?
    var bestWeight = 0.0

    var closed: Bool { marks.count >= Rules.STAGES || marks.last == 0 }
    var total: Int { scores.reduce(0, Rules.saturatingAdd) }
    var cleared: Int { marks.filter { $0 > 0 }.count }

    mutating func note(_ pick: BestPick, target: Int) {
        let w = pick.weight(target: target)
        guard !closed, best == nil || w > bestWeight else { return }
        best = pick
        bestWeight = w
    }

    mutating func endStage(score: Int, mark: Int) {
        guard !closed else { return }
        scores.append(max(0, score))
        marks.append(mark)
    }
}

extension RunState {
    /// The stage being played ends for the challenge. (Takes the score first: `duel?.f(value)` would overlap.)
    mutating func endDuelStage(mark: Int) {
        let score = value
        duel?.endStage(score: score, mark: mark)
    }

    mutating func noteDuel(_ pick: BestPick) {
        let goal = GameEngine.target(self)
        duel?.note(pick, target: goal)
    }
}

/// `?c=1-d-<seed>-<lv>-<scores>-<marks>-<best>`; numbers in base 36, lists joined with ".".
/// best = stage.danger.p%.(a|m).n×100.delta.to.hit, or 0.
struct DuelLink: Equatable {
    var daily: Bool
    var seed: UInt32
    var lv: Int
    var log: DuelLog

    /// nil when there is nothing worth sending: the attempt is not over, or it scored nothing.
    init?(run: RunState, log: DuelLog?) {
        guard let log, log.closed, log.total > 0 else { return nil }
        self.init(daily: run.mode == .daily, seed: run.seed, lv: run.lv, log: log)
    }

    init(daily: Bool, seed: UInt32, lv: Int, log: DuelLog) {
        self.daily = daily
        self.seed = seed
        self.lv = lv
        self.log = log
    }

    var code: String {
        func b36(_ n: Int) -> String { String(min(max(0, n), 78_364_164_095), radix: 36) }      // at most 7 digits, like the page
        var best = "0"
        if let b = log.best {
            best = [b.stage, b.danger, Int((b.p * 100).rounded())].map(b36).joined(separator: ".")
                + (b.op == .add ? ".a." : ".m.")
                + [Int((b.n * 100).rounded()), b.delta, b.to, b.hit ? 1 : 0].map(b36).joined(separator: ".")
        }
        return ["1", daily ? "d" : "f", b36(Int(seed)), "\(lv)", log.scores.map(b36).joined(separator: "."),
                log.marks.map(String.init).joined(), best].joined(separator: "-")
    }

    var url: URL { URL(string: AppLinks.playPage() + "?c=" + code)! }

    /// The same challenge in a shared result: `s` only tells the page's store button where the reader came from.
    var shareURL: URL { URL(string: AppLinks.playPage() + "?c=" + code + "&s=share")! }
}
