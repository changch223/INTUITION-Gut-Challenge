//
//  MascotView.swift
//  BoomOrBonus
//
//  The bomb that plays along: on the game screen it reacts to every pick, on the result card and the share image it
//  wears the run's mood, and the app icon is the same drawing. Plain SwiftUI shapes in a 100 x 100 space, scaled to
//  `size`; the cream outline ("sticker" edge) keeps it readable on every skin and on the cream sheets.
//

import SwiftUI

enum MascotMood: Equatable, CaseIterable {
    case idle, nervous, happy, amazed, cool, worried, relieved, boom
}

struct MascotView: View {
    var mood: MascotMood = .idle
    var size: CGFloat = 60
    var tint: Color = Theme.mascot
    /// The fuse tip flickers. Off in rendered images and with Reduce Motion.
    var animated = false

    var body: some View {
        ZStack {
            if mood == .boom { Blast().fill(Theme.gold).frame(width: 100, height: 100) }
            fuse
            cap
            Circle().fill(body3D).frame(width: 66, height: 66)
                .overlay(Circle().stroke(Theme.ink, lineWidth: 4))
                .position(x: 48, y: 60)
            Ellipse().fill(Color.white.opacity(mood == .boom ? 0.12 : 0.4))
                .frame(width: 15, height: 9).rotationEffect(.degrees(-35)).position(x: 30, y: 41)
            face
        }
        .frame(width: 100, height: 100)
        .scaleEffect(size / 100)
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private var base: Color { mood == .boom ? Color(hex: 0x3A3550) : tint }

    private var body3D: RadialGradient {
        RadialGradient(colors: [base.mix(.white, 0.22), base, base.mix(.black, 0.28)],
                       center: UnitPoint(x: 0.34, y: 0.28), startRadius: 2, endRadius: 52)
    }

    private var cap: some View {
        RoundedRectangle(cornerRadius: 4).fill(base.mix(.black, 0.15))
            .frame(width: 22, height: 14)
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Theme.ink, lineWidth: 4))
            .rotationEffect(.degrees(32)).position(x: 67, y: 30)
    }

    private var fuse: some View {
        ZStack {
            let line = Path { p in
                p.move(to: CGPoint(x: 70, y: 25))
                p.addQuadCurve(to: CGPoint(x: 88, y: 18), control: CGPoint(x: 76, y: 8))
            }
            line.stroke(Theme.ink, style: StrokeStyle(lineWidth: 9, lineCap: .round))
            line.stroke(Color(hex: 0x8A5A2B), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            if mood != .boom {
                Spark(animated: animated, big: mood == .nervous || mood == .amazed).position(x: 89, y: 19)
            }
        }
    }

    // MARK: Face (centred on 48, 60)

    @ViewBuilder
    private var face: some View {
        switch mood {
        case .idle: eyes(look: .zero); smile(width: 14, depth: 6)
        case .nervous: eyes(look: CGSize(width: 2.5, height: 2)); wobble
        case .happy: arcEyes; openSmile(width: 22, depth: 14)
        case .amazed: eyes(look: .zero, wide: true); Ellipse().fill(dark).frame(width: 11, height: 14).position(x: 48, y: 76)
        case .cool: shades; smile(width: 18, depth: 7, tilt: -8)
        case .worried: eyes(look: CGSize(width: 0, height: 3)); brows; smile(width: 14, depth: -6)
        case .relieved: arcEyes; smile(width: 14, depth: 6); sweat
        case .boom: crossEyes; wobble
        }
    }

    private var dark: Color { Color(hex: 0x1A1430) }
    private var faceInk: Color { mood == .boom ? Theme.ink : dark }

    private func eyes(look: CGSize, wide: Bool = false) -> some View {
        let w: CGFloat = wide ? 18 : 15, h: CGFloat = wide ? 21 : 17
        return ForEach([CGFloat(36), 60], id: \.self) { x in
            ZStack {
                Ellipse().fill(Theme.ink).frame(width: w, height: h)
                Circle().fill(dark).frame(width: wide ? 7 : 8.5).offset(look)
                Circle().fill(.white).frame(width: 2.8).offset(x: look.width + 1.5, y: look.height - 2)
            }
            .position(x: x, y: 57)
        }
    }

    private var arcEyes: some View {
        ForEach([CGFloat(36), 60], id: \.self) { x in
            Path { p in
                p.move(to: CGPoint(x: x - 7, y: 59))
                p.addQuadCurve(to: CGPoint(x: x + 7, y: 59), control: CGPoint(x: x, y: 47))
            }
            .stroke(dark, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
        }
    }

    private var crossEyes: some View {
        ForEach([CGFloat(36), 60], id: \.self) { x in
            Path { p in
                p.move(to: CGPoint(x: x - 5, y: 52)); p.addLine(to: CGPoint(x: x + 5, y: 62))
                p.move(to: CGPoint(x: x + 5, y: 52)); p.addLine(to: CGPoint(x: x - 5, y: 62))
            }
            .stroke(faceInk, style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
        }
    }

    private var shades: some View {
        Path { p in
            p.addRoundedRect(in: CGRect(x: 24, y: 49, width: 21, height: 15), cornerSize: CGSize(width: 6, height: 6))
            p.addRoundedRect(in: CGRect(x: 51, y: 49, width: 21, height: 15), cornerSize: CGSize(width: 6, height: 6))
            p.addRect(CGRect(x: 43, y: 52, width: 10, height: 3.5))
        }
        .fill(dark)
        .overlay {
            Path { p in
                p.move(to: CGPoint(x: 29, y: 59)); p.addLine(to: CGPoint(x: 35, y: 53))
                p.move(to: CGPoint(x: 56, y: 59)); p.addLine(to: CGPoint(x: 62, y: 53))
            }
            .stroke(Color.white.opacity(0.75), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
        }
    }

    private var brows: some View {
        Path { p in
            p.move(to: CGPoint(x: 28, y: 46)); p.addLine(to: CGPoint(x: 41, y: 42))
            p.move(to: CGPoint(x: 68, y: 46)); p.addLine(to: CGPoint(x: 55, y: 42))
        }
        .stroke(dark, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
    }

    private var sweat: some View {
        Circle().fill(Color(hex: 0x9AE4FF)).frame(width: 8, height: 10).position(x: 75, y: 49)
    }

    private func smile(width: CGFloat, depth: CGFloat, tilt: Double = 0) -> some View {
        Path { p in
            p.move(to: CGPoint(x: 48 - width / 2, y: 74))
            p.addQuadCurve(to: CGPoint(x: 48 + width / 2, y: 74), control: CGPoint(x: 48, y: 74 + depth * 2))
        }
        .stroke(dark, style: StrokeStyle(lineWidth: 4, lineCap: .round))
        .rotationEffect(.degrees(tilt))
    }

    private func openSmile(width: CGFloat, depth: CGFloat) -> some View {
        Path { p in
            p.move(to: CGPoint(x: 48 - width / 2, y: 70))
            p.addLine(to: CGPoint(x: 48 + width / 2, y: 70))
            p.addQuadCurve(to: CGPoint(x: 48 - width / 2, y: 70), control: CGPoint(x: 48, y: 70 + depth * 2))
        }
        .fill(dark)
    }

    private var wobble: some View {
        Path { p in
            p.move(to: CGPoint(x: 38, y: 75))
            for i in 0..<4 {
                let x = 38 + CGFloat(i) * 5
                p.addQuadCurve(to: CGPoint(x: x + 5, y: 75), control: CGPoint(x: x + 2.5, y: i % 2 == 0 ? 70 : 80))
            }
        }
        .stroke(faceInk, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
    }
}

/// The burning end of the fuse.
private struct Spark: View {
    let animated: Bool
    let big: Bool
    @State private var flick = false

    var body: some View {
        ZStack {
            Star(points: 8, inner: 0.45).fill(Theme.gold).frame(width: 24, height: 24)
            Star(points: 8, inner: 0.5).fill(Color(hex: 0xFFF3C4)).frame(width: 12, height: 12)
        }
        .scaleEffect((big ? 1.25 : 1) * (flick ? 1.18 : 0.94))
        .rotationEffect(.degrees(flick ? 24 : 0))
        .onAppear {
            guard animated else { return }
            withAnimation(.easeInOut(duration: 0.28).repeatForever(autoreverses: true)) { flick = true }
        }
    }
}

struct Star: Shape {
    var points: Int
    var inner: CGFloat

    func path(in r: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: r.midX, y: r.midY), R = min(r.width, r.height) / 2
        for i in 0..<(points * 2) {
            let a = Double(i) * .pi / Double(points) - .pi / 2
            let q = i % 2 == 0 ? R : R * inner
            let pt = CGPoint(x: c.x + cos(a) * q, y: c.y + sin(a) * q)
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}

private struct Blast: Shape {
    func path(in r: CGRect) -> Path {
        Star(points: 11, inner: 0.72).path(in: r.offsetBy(dx: -2, dy: 8).insetBy(dx: -8, dy: -8))
    }
}

extension Color {
    /// Linear mix in sRGB, `t` = share of `other`. (Color.mix is iOS 18+.)
    func mix(_ other: Color, _ t: CGFloat) -> Color {
        var a: (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0), b = a
        UIColor(self).getRed(&a.0, green: &a.1, blue: &a.2, alpha: &a.3)
        UIColor(other).getRed(&b.0, green: &b.1, blue: &b.2, alpha: &b.3)
        return Color(.sRGB, red: a.0 + (b.0 - a.0) * t, green: a.1 + (b.1 - a.1) * t,
                     blue: a.2 + (b.2 - a.2) * t, opacity: a.3)
    }
}
