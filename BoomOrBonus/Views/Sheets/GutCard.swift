//
//  GutCard.swift
//  BoomOrBonus
//
//  直覺力 on the result sheet: the score, the type, and the arithmetic behind it in one sentence
//  (how many bombs the odds predicted, how many came), so it never looks like a made-up number.
//

import SwiftUI

struct GutCard: View {
    let reading: GutReading
    let tint: Color
    /// The best score before this run was beaten.
    let isBest: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                MascotView(mood: reading.type.mood, size: 78, tint: tint)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text("直覺力").font(.system(size: 13, weight: .bold)).foregroundStyle(Theme.inkMuted)
                        if isBest {
                            Text("新紀錄").font(.system(size: 11, weight: .bold)).foregroundStyle(Theme.goldText)
                                .padding(.horizontal, 7).padding(.vertical, 3).background(Theme.gold, in: Capsule())
                        }
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(verbatim: "\(shown)").font(Theme.number(48)).foregroundStyle(Theme.gold)
                            .contentTransition(.numericText(value: Double(shown)))
                        if let top = reading.topPercent {
                            Text("前 \(top)%").font(.system(size: 14, weight: .bold)).foregroundStyle(Theme.ink)
                                .lineLimit(1).minimumScaleFactor(0.7)
                        }
                    }
                    .frame(height: 50)
                    Text(verbatim: reading.type.name).font(Theme.number(18)).foregroundStyle(Theme.ink)
                        .lineLimit(1).minimumScaleFactor(0.6)
                }
                Spacer(minLength: 0)
            }
            Text(verbatim: reading.type.line).font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            Text("你選的 \(reading.picks) 張牌，照機率會爆 \(Fmt.dec1(reading.expected)) 次，實際爆了 \(reading.booms) 次。")
                .font(.system(size: 12.5)).foregroundStyle(Theme.inkMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LinearGradient(colors: [Theme.bgMid, Theme.night], startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 18))
        .task {
            if reduceMotion { shown = reading.score; return }
            try? await Task.sleep(nanoseconds: 350_000_000)
            withAnimation(.easeOut(duration: 0.8)) { shown = reading.score }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("直覺力 \(reading.score)，\(reading.type.name)，\(reading.type.line)"))
        .accessibilityIdentifier("result.gut")
    }
}
