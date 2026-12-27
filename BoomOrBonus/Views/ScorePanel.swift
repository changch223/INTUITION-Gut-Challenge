//
//  ScorePanel.swift
//  BoomOrBonus
//
//  The face, the score against its target ("31 / 56", the only place the target is written) and one line of words:
//  what just happened, or what the player is up against. The line has its own room, so nothing is ever covered.
//

import SwiftUI

struct ScorePanel<Chip: View>: View {
    let value: Int
    let target: Int
    let say: String
    /// `say` is a passing message (a toast), not the standing line.
    var isToast = false
    var mood: MascotMood = .idle
    var tint: Color = Theme.mascot
    @ViewBuilder let chip: Chip

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            mascot
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(verbatim: Fmt.int(value))
                        .font(Theme.number(54))
                        .tracking(-1.5)
                        .lineLimit(1)
                        .minimumScaleFactor(0.3)
                        .layoutPriority(1)
                        .contentTransition(.numericText(value: Double(value)))
                        .animation(reduceMotion ? nil : .easeOut(duration: 0.42), value: value)
                        .accessibilityLabel("分數 \(value)")
                        .accessibilityIdentifier("score")
                    Text(verbatim: "/ " + Fmt.int(target))
                        .font(Theme.number(22))
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .accessibilityLabel("目標 \(target)")
                        .accessibilityIdentifier("target")
                    Spacer(minLength: 0)
                    chip.fixedSize()
                }
                .frame(height: 58)
                Text(verbatim: say)
                    .appFont(15, .bold)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
                    .frame(maxWidth: .infinity, minHeight: 40, maxHeight: 40, alignment: .topLeading)
                    .accessibilityIdentifier(isToast ? "toast" : "say")
            }
        }
        .foregroundStyle(Theme.ink)
    }

    private var mascot: some View {
        MascotView(mood: mood, size: 76, tint: tint, animated: !reduceMotion)
            .keyframeAnimator(initialValue: CGSize(width: 1, height: 1), trigger: mood) { content, v in
                content.scaleEffect(x: reduceMotion ? 1 : v.width, y: reduceMotion ? 1 : v.height, anchor: .bottom)
            } keyframes: { _ in
                KeyframeTrack(\.width) {
                    SpringKeyframe(1.16, duration: 0.1); SpringKeyframe(0.92, duration: 0.12); SpringKeyframe(1, duration: 0.2)
                }
                KeyframeTrack(\.height) {
                    SpringKeyframe(0.84, duration: 0.1); SpringKeyframe(1.12, duration: 0.12); SpringKeyframe(1, duration: 0.2)
                }
            }
            .padding(.top, 4)
    }
}
