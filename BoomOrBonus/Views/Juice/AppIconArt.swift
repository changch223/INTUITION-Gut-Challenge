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
            RadialGradient(colors: [Color(hex: 0x5B6CFF), Color(hex: 0x2638DC), Color(hex: 0x121A86)],
                           center: UnitPoint(x: 0.5, y: 0.46), startRadius: 60, endRadius: 720)
            ForEach(0..<12, id: \.self) { i in
                Path { p in
                    p.move(to: CGPoint(x: 512, y: 512))
                    p.addLine(to: CGPoint(x: 512 - 120, y: -400))
                    p.addLine(to: CGPoint(x: 512 + 120, y: -400))
                }
                .fill(Color.white.opacity(0.055))
                .rotationEffect(.degrees(Double(i) * 30 + 10))
            }
            card(Theme.ink, symbol: "+", ink: Theme.night).rotationEffect(.degrees(-17)).offset(x: -235, y: 40)
            card(Theme.night, symbol: "×", ink: Theme.gold).rotationEffect(.degrees(17)).offset(x: 235, y: 40)
            MascotView(mood: .cool, size: 860).offset(x: 12, y: 6)
                .shadow(color: .black.opacity(0.35), radius: 30, y: 24)
        }
        .frame(width: 1024, height: 1024)
        .clipped()
    }

    private func card(_ fill: Color, symbol: String, ink: Color) -> some View {
        RoundedRectangle(cornerRadius: 70).fill(fill)
            .overlay(RoundedRectangle(cornerRadius: 70).stroke(Theme.ink, lineWidth: 18))
            .overlay(alignment: .topLeading) {
                Text(verbatim: symbol).font(Theme.number(190)).foregroundStyle(ink).padding(.leading, 40).padding(.top, 10)
            }
            .frame(width: 470, height: 680)
            .shadow(color: .black.opacity(0.3), radius: 24, y: 16)
    }
}
#endif
