//
//  BestPickCard.swift
//  BoomOrBonus
//
//  勝負の1手: the boldest pick that paid off, as the hero of the result sheet.
//

import SwiftUI

extension BestPick {
    var face: GameViewModel.CardFace {
        .init(card: Card(danger: danger, p: p, op: op, n: n, boom: false), preview: to, peek: false)
    }
}

struct MiniCard: View {
    let best: BestPick
    var width: CGFloat = 104

    var body: some View {
        CardFront(face: best.face, size: .mini)
            .frame(width: width, height: width * 1.32)
            .background { CardLevel(card: best.face.card) }
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .environment(\.dynamicTypeSize, .large)
    }
}

struct BestPickCard: View {
    let best: BestPick

    var body: some View {
        HStack(spacing: 14) {
            MiniCard(best: best)
            VStack(alignment: .leading, spacing: 3) {
                Text("今天的關鍵一手").appFont(15, .bold).foregroundStyle(Theme.sheetBody)
                Text(verbatim: "+" + Fmt.int(best.delta)).font(Theme.number(44)).foregroundStyle(Theme.sheetPrimary)
                    .lineLimit(1).minimumScaleFactor(0.4)
                Text("落空率 \(Int((best.p * 100).rounded()))%，還是選了").appFont(15, .bold)
                    .fixedSize(horizontal: false, vertical: true)
                Text(best.hit ? "第 \(best.stage) 關，靠這一手過關" : "第 \(best.stage) 關").appFont(15)
                    .foregroundStyle(Theme.sheetBody)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(Theme.sheetText)
        .padding(14)
        .background(Color(hex: 0xDFE2FF), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("result.best")
    }
}
