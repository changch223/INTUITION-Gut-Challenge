//
//  AppIconArt.swift
//  BoomOrBonus
//
//  The app icon as a view, so the icon and the mascot on screen can never drift apart.
//  `RenderAssetsTests` writes it to a 1024 px PNG (see there); the app itself never shows it.
//

#if DEBUG
import SwiftUI

struct AppIconArt: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x4356FF), Color(hex: 0x2638DC), Color(hex: 0x131C96)], startPoint: .top, endPoint: .bottom)
            // The two cards of the game: a safe one and a risky one, coloured in as high as their chance to miss.
            card(Theme.level(1), height: 0.22).rotationEffect(.degrees(-13)).offset(x: -268, y: 4)
            card(Theme.level(4), height: 0.62).rotationEffect(.degrees(13)).offset(x: 268, y: 4)
            MascotView(mood: .cool, size: 800, animated: false).compositingGroup().offset(y: 14)
                .shadow(color: .black.opacity(0.32), radius: 34, y: 26)
        }
        .frame(width: 1024, height: 1024)
        .clipped()
    }

    private func card(_ color: Color, height: CGFloat) -> some View {
        Theme.ink
            .overlay(alignment: .bottom) { color.frame(height: 800 * height) }
            .frame(width: 480, height: 800)
            .clipShape(RoundedRectangle(cornerRadius: 96, style: .continuous))
            .shadow(color: .black.opacity(0.25), radius: 24, y: 16)
    }
}
#endif
