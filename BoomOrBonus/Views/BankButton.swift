//
//  BankButton.swift
//  BoomOrBonus
//
//  The progress bar that becomes the button: it fills up to the target, then turns gold and clears the stage.
//

import SwiftUI

struct BankButton: View {
    let run: RunState
    let enabled: Bool
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var glow = false

    private var target: Int { GameEngine.target(run) }
    private var stretch: Int { GameEngine.stretch(run) }
    private var ready: Bool { GameEngine.canClear(run) }
    private var fraction: Double { min(1, max(0, Double(run.value) / Double(max(1, target)))) }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                title.appFont(ready ? 19 : 17, .heavy)
                if ready { subtitle.appFont(15, .semibold) }
            }
            .multilineTextAlignment(.center)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(ready ? Theme.goldText : Theme.ink)
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity)
            .frame(height: 62)
            .background {
                if ready { Theme.gold } else {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Color.white.opacity(0.14)
                            Theme.ready.frame(width: geo.size.width * fraction)
                        }
                    }
                    .animation(reduceMotion ? nil : .timingCurve(0.2, 0.8, 0.2, 1, duration: 0.45), value: fraction)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay {
                if ready {
                    RoundedRectangle(cornerRadius: 22)
                        .stroke(Theme.gold.opacity(0.4), lineWidth: 5)
                        .padding(-3)
                        .opacity(glow ? 1 : 0)
                }
            }
        }
        .buttonStyle(FlatPress())
        .disabled(!ready || !enabled)
        .onChange(of: ready) { _, isReady in updateGlow(isReady) }
        .onAppear { updateGlow(ready) }
        .accessibilityLabel(a11y)
        .accessibilityIdentifier("bank")
    }

    private func updateGlow(_ on: Bool) {
        if on && !reduceMotion {
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { glow = true }
        } else {
            withAnimation(.linear(duration: 0)) { glow = on }
        }
    }

    private var title: Text {
        if ready { return Text("過關，拿 $\(GameEngine.reward(run))") }
        if run.value >= target { return Text("先選 1 手才能過關") }
        return Text("離過關還差 \(Fmt.int(target - run.value)) 分")
    }

    private var subtitle: Text {
        run.value < stretch ? Text("還要拚嗎？再 \(Fmt.int(stretch - run.value)) 分多 $3") : Text("超標達成！")
    }

    private var a11y: String {
        if ready { return String(localized: "過關，拿 \(GameEngine.reward(run)) 金幣") }
        if run.value >= target { return String(localized: "先選 1 手才能過關") }
        return String(localized: "達到 \(target) 分才能過關，還差 \(target - run.value) 分")
    }
}

/// Like `.plain`, but a disabled button keeps its colours: here the bar and its text are information.
private struct FlatPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.8 : 1)
    }
}
