//
//  BurstView.swift
//  BoomOrBonus
//
//  Particles over a revealed card: confetti for a safe pick (more of it the more dangerous the card was), shards,
//  smoke and a shock ring for an explosion. One short Canvas animation that ends by itself; never shown with
//  Reduce Motion (the caller checks). The scatter comes from a seeded generator, so a redraw does not jump.
//

import SwiftUI

struct BurstView: View {
    enum Kind: Equatable {
        case safe(intensity: Double)     // 0...1
        case boom
        case shield
    }

    let kind: Kind
    var seed: UInt32 = 1

    private static let life = 0.95
    @State private var start = Date()
    @State private var done = false

    var body: some View {
        TimelineView(.animation(paused: done)) { context in
            let t = min(1, context.date.timeIntervalSince(start) / Self.life)
            Canvas { ctx, size in
                if t < 1 { draw(&ctx, size, t) }
            }
        }
        .padding(-70)                    // the pieces fly past the card's edge
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task {
            start = Date()
            try? await Task.sleep(nanoseconds: UInt64(Self.life * 1.1e9))
            done = true
        }
    }

    private var palette: [Color] {
        switch kind {
        case .safe: return [Theme.gold, Theme.ink, Color(hex: 0x7CF5D3), Theme.mint]
        case .boom: return [Theme.gold, Color(hex: 0xFF7A2F), Theme.red, Color(hex: 0x2A2340)]
        case .shield: return [Color(hex: 0xC9D1FF), .white, Color(hex: 0x8FA0FF)]
        }
    }

    private var count: Int {
        switch kind {
        case .safe(let i): return 12 + Int(i * 34)
        case .boom: return 54
        case .shield: return 18
        }
    }

    private func draw(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double) {
        let c = CGPoint(x: size.width / 2, y: size.height / 2)
        let out = 1 - pow(1 - t, 3)                 // fast, then settling
        let boom = kind == .boom
        var r = Mulberry32(seed &* 2654435761 &+ 7)

        // Shock ring.
        let radius = (boom ? 190.0 : 120.0) * out
        ctx.stroke(Path(ellipseIn: CGRect(x: c.x - radius, y: c.y - radius, width: radius * 2, height: radius * 2)),
                   with: .color((boom ? Theme.gold : Theme.ink).opacity(0.7 * (1 - t))), lineWidth: (boom ? 16 : 7) * (1 - t))

        for i in 0..<count {
            let angle = r.next() * 2 * .pi
            let speed = (boom ? 70 : 55) + r.next() * (boom ? 170 : 110)
            let s = (boom ? 5 : 4) + r.next() * (boom ? 12 : 7)
            let spin = (r.next() - 0.5) * 14
            let x = c.x + cos(angle) * speed * out
            let y = c.y + sin(angle) * speed * out + 130 * t * t      // gravity
            var piece = ctx
            piece.opacity = t < 0.55 ? 1 : max(0, 1 - (t - 0.55) / 0.45)
            piece.translateBy(x: x, y: y)
            piece.rotate(by: .radians(spin * t))
            let rect = CGRect(x: -s / 2, y: -s / 2, width: s, height: i % 3 == 0 ? s : s * 0.55)
            let shape = i % 4 == 0 ? Path(ellipseIn: rect) : Path(roundedRect: rect, cornerRadius: 1.5)
            piece.fill(shape, with: .color(palette[i % palette.count]))
        }
    }
}

/// The edge of the screen warms up while a streak runs: nothing at 0-1, full at 8 in a row.
struct HeatGlow: View {
    let streak: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false

    private var heat: Double { min(1, max(0, Double(streak - 1) / 7)) }

    var body: some View {
        ZStack {
            LinearGradient(colors: [.clear, Color(hex: 0xFF7A2F).opacity(0.55)], startPoint: .center, endPoint: .bottom)
            LinearGradient(colors: [Theme.gold.opacity(0.28), .clear], startPoint: .top, endPoint: .center)
        }
        .opacity(heat * (pulse ? 1 : 0.72))
        .animation(.easeOut(duration: 0.4), value: streak)
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { pulse = true }
        }
    }
}
