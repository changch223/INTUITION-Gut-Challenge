//
//  RuleBanner.swift
//  BoomOrBonus
//
//  This stage's rule in one sentence. A boss stage is coral, the others translucent.
//

import SwiftUI

struct RuleBanner: View {
    let boss: BossID?
    let mod: ModID?

    var body: some View {
        if let boss {
            banner(String(localized: "魔王：\(boss.displayDescription)"), background: Theme.miss, foreground: Theme.night)
        } else if let mod {
            banner(mod.displayDescription, background: Color.white.opacity(0.16), foreground: Theme.ink)
        }
    }

    private func banner(_ text: String, background: Color, foreground: Color) -> some View {
        Text(verbatim: text)
            .appFont(15, .semibold)
            .foregroundStyle(foreground)
            .lineLimit(2)
            .minimumScaleFactor(0.8)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12).padding(.vertical, 7)
            .background(background, in: RoundedRectangle(cornerRadius: 12))
            .accessibilityIdentifier("ruleBanner")
    }
}
