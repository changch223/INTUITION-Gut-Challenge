//
//  PicksStreakRow.swift
//  BoomOrBonus
//
//  Picks left and the streak, both as dots. The streak dots end where its bonus does.
//

import SwiftUI

struct PicksStreakRow: View {
    let run: RunState
    var showsStreak = true

    private var total: Int { max(run.stagePicksAtStart, run.picks) }
    private var smult: Double { GameEngine.smult(run) }
    /// Hits in a row until the multiplier stops growing.
    private var streakCap: Int {
        Int(((run.has(.hot) ? 3 : 2) - 1) / (GameEngine.modOf(run) == .heat ? 0.5 : 0.25))
    }

    /// Late in a run there can be nine picks and eight streak marks: the dots get smaller until the row fits.
    var body: some View {
        ViewThatFits(in: .horizontal) {
            row(1)
            row(0.75)
            row(0.55)
        }
        .foregroundStyle(Theme.ink)
        .frame(height: 24)
    }

    private func row(_ k: CGFloat) -> some View {
        HStack(spacing: 6) {
            HStack(spacing: 4) {
                Text("剩 \(run.picks) 手").appFont(15, .bold).lineLimit(1).fixedSize()
                dots(total, filled: run.picks, color: Theme.ink, size: (total > 9 ? 7 : 10) * k)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("剩 \(run.picks) 手，共 \(total) 手")
            .accessibilityIdentifier("picks")
            Spacer(minLength: 4)
            if showsStreak {
                HStack(spacing: 4) {
                    Text("連中").appFont(15, .bold).lineLimit(1).minimumScaleFactor(0.7)
                    dots(streakCap, filled: run.streak, color: Theme.gold, size: streakCap > 4 ? max(5, 6 * k) : 10 * k)
                    Text(verbatim: "×\(Fmt.num(smult))").font(Theme.number(16)).lineLimit(1).fixedSize()
                        .foregroundStyle(run.streak > 0 ? Theme.gold : Theme.ink)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(run.streak > 0 ? "連中 \(run.streak)，得分乘 \(Fmt.num(smult))" : "連中 0")
            }
        }
    }

    private func dots(_ n: Int, filled: Int, color: Color, size: CGFloat) -> some View {
        HStack(spacing: size < 6 ? 2 : size < 9 ? 3 : 4) {
            ForEach(0..<n, id: \.self) { i in
                Circle().fill(i < filled ? color : Color.white.opacity(0.24)).frame(width: size, height: size)
            }
        }
    }
}
