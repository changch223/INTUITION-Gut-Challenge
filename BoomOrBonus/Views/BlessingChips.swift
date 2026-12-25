//
//  BlessingChips.swift
//  BoomOrBonus
//
//  02-screens-ux.md §2.5.
//

import SwiftUI

struct BlessingChips: View {
    let blessings: [BlessingID: Int]

    var body: some View {
        if !blessings.isEmpty {
            WrapLayout(spacing: 5) {
                // Declaration order keeps the row stable between renders.
                ForEach(BlessingID.allCases.filter { blessings[$0] != nil }, id: \.self) { b in
                    let n = blessings[b] ?? 0
                    Text(verbatim: n > 1 ? "\(b.displayName) ×\(n)" : b.displayName)
                        .appFont(16, .semibold)
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Color.white.opacity(0.14), in: Capsule())
                        .accessibilityLabel(n > 1 ? "祝福 \(b.displayName) \(n) 層" : "祝福 \(b.displayName)")
                }
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
    }
}

/// Left-aligned items that wrap onto a second line when a language's text (Russian) does not fit in one row.
struct WrapLayout: Layout {
    var spacing: CGFloat

    private func rows(_ subviews: Subviews, width: CGFloat) -> (positions: [CGPoint], size: CGSize) {
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, maxX: CGFloat = 0
        var points: [CGPoint] = []
        for v in subviews {
            let s = v.sizeThatFits(ProposedViewSize(width: width.isFinite ? width : nil, height: nil))
            if x > 0, x + s.width > width { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            points.append(CGPoint(x: x, y: y))
            x += s.width + spacing
            rowHeight = max(rowHeight, s.height)
            maxX = max(maxX, x - spacing)
        }
        return (points, CGSize(width: maxX, height: y + rowHeight))
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        // Takes the whole offered width: placing in a width trimmed to the longest row could wrap once more than measured.
        let size = rows(subviews, width: proposal.width ?? .infinity).size
        guard let width = proposal.width, width.isFinite else { return size }
        return CGSize(width: max(width, size.width), height: size.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let r = rows(subviews, width: bounds.width)
        for (v, p) in zip(subviews, r.positions) {
            v.place(at: CGPoint(x: bounds.minX + p.x, y: bounds.minY + p.y), proposal: ProposedViewSize(width: bounds.width, height: nil))
        }
    }
}
