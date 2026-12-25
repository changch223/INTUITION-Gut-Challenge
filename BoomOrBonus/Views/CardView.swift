//
//  CardView.swift
//  BoomOrBonus
//
//  A card is coloured in from the bottom, as high as its chance to miss: 60% = six tenths of the card. A tag on top
//  says where a hit would land (clear / bonus). Tapping it turns it over; the back is the result.
//

import SwiftUI

struct CardView: View {
    let face: GameViewModel.CardFace
    let isArmed: Bool
    let isDimmed: Bool
    let reveal: GameViewModel.Reveal?
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var card: Card { face.card }
    private var isFog: Bool { card.fog }
    private var percent: Int { Int((card.p * 100).rounded()) }

    var body: some View {
        Button(action: action) {
            Color.clear
                .modifier(Flip(angle: reveal == nil ? 0 : 180, front: front, back: back))
                .accessibilityHidden(true)
        }
        .buttonStyle(CardPressStyle())
        .scaleEffect(scale)
        .opacity(isDimmed ? 0.4 : 1)
        .animation(reduceMotion ? nil : .timingCurve(0.3, 0.9, 0.35, 1.08, duration: 0.42), value: reveal)
        .animation(.easeOut(duration: reduceMotion ? 0.1 : 0.16), value: isArmed)
        .animation(.easeOut(duration: 0.2), value: isDimmed)
        .overlay { burst }
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { action() }
        .accessibilityLabel(accessibilityText)
        // The pieces fly past the card; without this they would stretch its accessibility frame over its neighbours.
        .contentShape(.accessibility, RoundedRectangle(cornerRadius: 24))
        .zIndex(reveal == nil ? 0 : 1)
    }

    /// A hit on a card that was at least as likely to miss as not.
    private var narrowEscape: Bool { card.p >= 0.5 }

    @ViewBuilder
    private var burst: some View {
        if let reveal, !reduceMotion {
            switch reveal {
            case .safe: BurstView(kind: .safe(intensity: min(1, card.p / 0.6)), seed: UInt32(card.danger))
            case .shield, .defuse: BurstView(kind: .shield)
            case .boom: EmptyView()
            }
        }
    }

    private var scale: CGFloat {
        if reveal != nil { return 1 }
        if isArmed { return 1.04 }
        if isDimmed { return 0.96 }
        return 1
    }

    // MARK: Front

    private var front: some View {
        ViewThatFits(in: .vertical) {
            CardFront(face: face, size: .large)
            CardFront(face: face, size: .compact)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { CardLevel(card: card) }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    // MARK: Back

    private var back: some View {
        VStack(spacing: 6) {
            switch reveal {
            case .safe(let delta):
                Text(verbatim: "+\(Fmt.int(delta))").font(Theme.number(50))
                if narrowEscape { Text("神迴避！").appFont(19, .heavy) }
            case .boom(let lost):
                MascotView(mood: .miss, size: 64, tint: Theme.ink)
                Group { if lost > 0 { Text("落空 −\(Fmt.int(lost))") } else { Text("落空") } }.font(Theme.number(28))
                Text("扣 1 手").appFont(16, .semibold)
            case .shield, .defuse:
                MascotView(mood: .relieved, size: 64)
                Text(reveal == .shield ? "保命符擋下" : "勾銷成功").appFont(20, .bold)
                Text("不扣手數").appFont(16, .semibold)
            case nil:
                EmptyView()
            }
        }
        .foregroundStyle(Theme.night)
        .multilineTextAlignment(.center)
        .lineLimit(2)
        .minimumScaleFactor(0.5)
        .padding(8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(backColor)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var backColor: Color {
        switch reveal {
        case .safe: return Theme.mint
        case .boom: return Theme.miss
        default: return Theme.shieldSaved
        }
    }

    // MARK: VoiceOver

    private var accessibilityText: String {
        if let reveal {
            switch reveal {
            case .safe(let d): return String(localized: "安全，得 \(d) 分")
            case .boom(let lost): return lost > 0 ? String(localized: "落空，扣 1 手，分數減 \(lost)") : String(localized: "落空，扣 1 手")
            case .shield: return String(localized: "保命符擋下，不扣手數")
            case .defuse: return String(localized: "勾銷成功，不扣手數")
            }
        }
        var text: String
        if isFog {
            text = String(localized: "蓋住的牌，分數和危險度不明")
        } else if card.op == .add {
            text = String(localized: "加 \(Int(card.n)) 分，危險度 \(card.danger) 格，落空機率 \(percent)%")
        } else {
            text = String(localized: "乘 \(Fmt.num(card.n))，危險度 \(card.danger) 格，落空機率 \(percent)%")
        }
        if face.peek { text += card.boom ? String(localized: "，透視：會落空") : String(localized: "，透視：安全") }
        else if let tag = face.reach { text = Fmt.join([text, tag.name]) }
        return text
    }
}

/// The colour that rises from the bottom of a card.
struct CardLevel: View {
    let card: Card

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                Theme.ink
                if !card.fog { Theme.level(card.danger).frame(height: geo.size.height * card.p) }
            }
        }
    }
}

/// What is printed on a card. Also drawn small on the result sheet and the share picture.
struct CardFront: View {
    enum Size { case large, compact, mini }
    let face: GameViewModel.CardFace
    let size: Size

    private var card: Card { face.card }

    var body: some View {
        VStack(spacing: 0) {
            if size != .mini { tag.frame(height: size == .large ? 40 : 26, alignment: .top) }
            Spacer(minLength: 0)
            Text(verbatim: card.fog ? "?" : (card.op == .add ? "+\(Fmt.int(Int(card.n)))" : "×\(Fmt.num(card.n))"))
                .font(Theme.number(size == .large ? 58 : size == .compact ? 42 : 32))
                .tracking(-1)
                .lineLimit(1).minimumScaleFactor(0.5)
            Text(card.fog ? "翻開才知道" : "中了變 \(Fmt.int(face.preview))")
                .appFont(size == .mini ? 13 : 16, .bold)
                .lineLimit(1).minimumScaleFactor(0.6)
            Spacer(minLength: 0)
            Text(card.fog ? "落空 ?" : "落空 \(Int((card.p * 100).rounded()))%")
                .appFont(size == .mini ? 13 : 17, .heavy)
                .lineLimit(1).minimumScaleFactor(0.6)
        }
        .foregroundStyle(Theme.night)
        .padding(.horizontal, 6)
        .padding(.vertical, size == .large ? 14 : 8)
        .frame(minHeight: size == .large ? 210 : 0)
    }

    @ViewBuilder
    private var tag: some View {
        if face.peek {
            pill(card.boom ? Text("會落空") : Text("安全"), card.boom ? Theme.danger4 : Theme.danger1, .white)
        } else if let reach = face.reach {
            pill(Text(verbatim: reach.name), reach == .bonus ? Theme.gold : Theme.mint, Theme.night)
        }
    }

    private func pill(_ text: Text, _ color: Color, _ ink: Color) -> some View {
        text.appFont(15, .heavy).lineLimit(1).minimumScaleFactor(0.7)
            .foregroundStyle(ink).padding(.horizontal, 12).padding(.vertical, 4)
            .background(color, in: Capsule())
    }
}

/// Turns from front to back; the side is swapped at 90 degrees so only one is ever drawn.
private struct Flip<Front: View, Back: View>: ViewModifier, Animatable {
    var angle: Double
    let front: Front
    let back: Back

    var animatableData: Double {
        get { angle }
        set { angle = newValue }
    }

    func body(content: Content) -> some View {
        content.overlay {
            if angle < 90 { front } else { back.rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0)) }
        }
        .contentShape(RoundedRectangle(cornerRadius: 24))
        .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
    }
}

private struct CardPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed ? 0.97 : 1)
    }
}
