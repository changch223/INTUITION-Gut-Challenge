//
//  Look.swift
//  Shared by the app and the widget
//
//  The "++" face: the two pluses of INTUITION++ are its eyes. On the game screen it reacts to every pick, on the
//  result card and the share image it wears the run's mood, and the app icon and the widget are the same drawing.
//  Plain SwiftUI shapes in a 100 x 100 space, scaled to `size`.
//

import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }

    /// Linear mix in sRGB, `t` = share of `other`. (Color.mix is iOS 18+.)
    func mix(_ other: Color, _ t: CGFloat) -> Color {
        var a: (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0), b = a
        UIColor(self).getRed(&a.0, green: &a.1, blue: &a.2, alpha: &a.3)
        UIColor(other).getRed(&b.0, green: &b.1, blue: &b.2, alpha: &b.3)
        return Color(.sRGB, red: a.0 + (b.0 - a.0) * t, green: a.1 + (b.1 - a.1) * t,
                     blue: a.2 + (b.2 - a.2) * t, opacity: a.3)
    }
}

enum MascotMood: Equatable, CaseIterable {
    case idle, nervous, happy, amazed, cool, worried, relieved, miss
}

struct MascotView: View {
    var mood: MascotMood = .idle
    var size: CGFloat = 60
    var tint: Color = MascotView.gold
    /// Blinks now and then. Off in rendered images, the widget and with Reduce Motion.
    var animated = false

    static let gold = Color(hex: 0xFFB21E)
    private static let ink = Color(hex: 0x10133A)
    private static let cream = Color(hex: 0xFFFCF2)
    @State private var blink = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous).fill(tint.mix(.black, 0.24))
                .frame(width: 80, height: 80).position(x: 50, y: 55)
            RoundedRectangle(cornerRadius: 24, style: .continuous).fill(tint)
                .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Self.cream, lineWidth: 4))
                .frame(width: 84, height: 84).position(x: 50, y: 49)
            eyes.scaleEffect(y: blink ? 0.12 : 1, anchor: UnitPoint(x: 0.5, y: eye.y / 100))
            mouth
        }
        .frame(width: 100, height: 100)
        .scaleEffect(size / 100)
        .frame(width: size, height: size)
        .accessibilityHidden(true)
        .task(id: animated) {
            guard animated else { return }
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64.random(in: 2_400_000_000...4_800_000_000))
                withAnimation(.easeIn(duration: 0.07)) { blink = true }
                try? await Task.sleep(nanoseconds: 90_000_000)
                withAnimation(.easeOut(duration: 0.1)) { blink = false }
            }
        }
    }

    /// Half length and thickness of the pluses, and their height on the face.
    private var eye: (r: CGFloat, w: CGFloat, y: CGFloat) {
        switch mood {
        case .idle: return (8, 5, 46)
        case .nervous: return (6, 5, 46)
        case .happy, .cool: return (11, 7, 44)
        case .amazed: return (13, 7, 42)
        case .relieved: return (9, 5, 45)
        case .worried, .miss: return (6, 5, 50)
        }
    }

    private func line(_ w: CGFloat, _ draw: @escaping (inout Path) -> Void) -> some View {
        Path(draw).stroke(Self.ink, style: StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round))
    }

    private var eyes: some View {
        let e = eye
        return ZStack {
            line(e.w) { p in
                for x in [CGFloat(33), 67] {
                    p.move(to: CGPoint(x: x - e.r, y: e.y)); p.addLine(to: CGPoint(x: x + e.r, y: e.y))
                    p.move(to: CGPoint(x: x, y: e.y - e.r)); p.addLine(to: CGPoint(x: x, y: e.y + e.r))
                }
            }
            if mood == .miss || mood == .worried {
                line(4) { p in
                    p.move(to: CGPoint(x: 23, y: 38)); p.addLine(to: CGPoint(x: 36, y: 33))
                    p.move(to: CGPoint(x: 77, y: 38)); p.addLine(to: CGPoint(x: 64, y: 33))
                }
            }
        }
    }

    @ViewBuilder
    private var mouth: some View {
        switch mood {
        case .idle, .relieved: curve(41, 59, 70, 78)
        case .cool: line(5) { p in p.move(to: CGPoint(x: 36, y: 70)); p.addQuadCurve(to: CGPoint(x: 65, y: 66), control: CGPoint(x: 52, y: 84)) }
        case .miss, .worried: curve(41, 59, 77, 68)
        case .happy:
            Path { p in
                p.move(to: CGPoint(x: 34, y: 65)); p.addLine(to: CGPoint(x: 66, y: 65))
                p.addQuadCurve(to: CGPoint(x: 34, y: 65), control: CGPoint(x: 50, y: 93))
            }
            .fill(Self.ink)
        case .amazed: Ellipse().fill(Self.ink).frame(width: 15, height: 18).position(x: 50, y: 74)
        case .nervous:
            line(4) { p in
                p.move(to: CGPoint(x: 38, y: 73))
                for i in 0..<3 {
                    let x = 38 + CGFloat(i) * 8
                    p.addQuadCurve(to: CGPoint(x: x + 8, y: 73), control: CGPoint(x: x + 4, y: i % 2 == 0 ? 66 : 80))
                }
            }
        }
    }

    private func curve(_ x0: CGFloat, _ x1: CGFloat, _ y: CGFloat, _ cy: CGFloat) -> some View {
        line(5) { p in p.move(to: CGPoint(x: x0, y: y)); p.addQuadCurve(to: CGPoint(x: x1, y: y), control: CGPoint(x: (x0 + x1) / 2, y: cy)) }
    }
}
