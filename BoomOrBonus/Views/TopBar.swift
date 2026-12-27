//
//  TopBar.swift
//  BoomOrBonus
//
//  The six stages as a track (bosses are square), the coins, the records and the menu. Every button is 44 pt.
//  `RunChip` sits in the score panel: the difficulty in free play, the attempt in the daily challenge; both open
//  the difficulty sheet (picking a level there switches to free play and leaves the daily run alone).
//

import SwiftUI

struct TopBar: View {
    let run: RunState
    var menuEnabled = true
    var openMenu: () -> Void = {}
    var recordsEnabled = true
    var openRecords: () -> Void = {}

    var body: some View {
        HStack(spacing: 6) {
            track
            Spacer(minLength: 0)
            Text(verbatim: "$\(run.coins)")
                .font(Theme.number(17))
                .lineLimit(1)
                .foregroundStyle(Theme.goldText)
                .padding(.horizontal, 11).padding(.vertical, 6)
                .background(Theme.gold, in: Capsule())
                .accessibilityLabel("金幣 \(run.coins)")
            HStack(spacing: 0) {
                button("star.fill", enabled: recordsEnabled, action: openRecords)
                    .accessibilityLabel("我的紀錄")
                    .accessibilityIdentifier("topbar.records")
                button("questionmark", enabled: menuEnabled, action: openMenu)
                    .accessibilityLabel("選單")
                    .accessibilityIdentifier("topbar.menu")
            }
            .padding(.trailing, -4)
        }
        .foregroundStyle(Theme.ink)
        .frame(height: 44)
    }

    @ViewBuilder
    private var track: some View {
        if run.endless {
            Text("無盡 第 \(run.stage) 關")
                .appFont(16, .bold)
                .lineLimit(1).minimumScaleFactor(0.7)
        } else {
            HStack(spacing: 4) { ForEach(1...Rules.STAGES, id: \.self) { step($0) } }
                .accessibilityRepresentation { Text("第 \(run.stage) 關 / \(Rules.STAGES)") }
        }
    }

    private func step(_ s: Int) -> some View {
        let now = s == run.stage, done = s < run.stage
        let side: CGFloat = now ? 30 : 22
        return Group {
            if done { Image(systemName: "checkmark").appFont(13, .black) }
            else { Text(verbatim: "\(s)").font(Theme.number(now ? 17 : 13)) }
        }
        .foregroundStyle(now || done ? Theme.night : Theme.ink)
        .frame(width: side, height: side)
        .background(now ? Theme.ink : done ? Theme.mint : Color.white.opacity(0.2),
                    in: RoundedRectangle(cornerRadius: GameEngine.bossOf(stage: s) == nil ? side / 2 : side * 0.24))
    }

    private func button(_ symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).appFont(16, .bold)
                .frame(width: 36, height: 36)
                .background(Color.white.opacity(0.16), in: Circle())
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}

struct RunChip: View {
    let run: RunState
    let enabled: Bool
    let open: () -> Void

    var body: some View {
        let daily = run.mode == .daily
        Button(action: open) {
            Text(daily ? "第 \(run.attempt) 次 ▾" : "\(Rules.difficultyName(run.lv)) ▾")
                .appFont(16, .bold)
                .lineLimit(1)
                .padding(.horizontal, 11).padding(.vertical, 6)
                .overlay(Capsule().stroke(Color.white.opacity(0.45), lineWidth: 1.5))
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(daily ? "今日挑戰，\(DayKey.monthDay(run.day))，第 \(run.attempt) 次"
                                  : "練習，難度「\(Rules.difficultyName(run.lv))」，選擇難度")
        .accessibilityHint(daily ? "選擇難度" : "")
        .accessibilityIdentifier(daily ? "topbar.day" : "topbar.level")
    }
}
