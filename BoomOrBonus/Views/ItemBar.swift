//
//  ItemBar.swift
//  BoomOrBonus
//
//  Only what the player has. The shield works by itself; tapping it says so.
//

import SwiftUI

struct ItemBar: View {
    let run: RunState
    let enabled: Bool
    let use: (ItemID) -> Void

    private func count(_ item: ItemID) -> Int {
        switch item {
        case .shield: return run.shield
        case .peek: return run.inventory.peek
        case .roll: return run.inventory.roll
        case .dbl: return run.inventory.dbl
        }
    }

    private func armed(_ item: ItemID) -> Bool {
        (item == .peek && run.peekArmed) || (item == .dbl && run.doubleArmed)
    }

    private var owned: [ItemID] { [.shield, .peek, .roll, .dbl].filter { count($0) > 0 || armed($0) } }

    var body: some View {
        if !owned.isEmpty {
            HStack(spacing: 8) { ForEach(owned, id: \.self) { cell($0) } }
        }
    }

    private func cell(_ item: ItemID) -> some View {
        let on = armed(item), n = count(item)
        return Button { use(item) } label: {
            // Icon beside the words; above them when four items (or a long language) leave no room.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6) { icon(item); words(item, on: on, n: n) }
                VStack(spacing: 2) { icon(item); words(item, on: on, n: n) }
            }
            .foregroundStyle(on ? Theme.goldText : Theme.ink)
            .frame(maxWidth: .infinity, minHeight: 52)
            .padding(.horizontal, 4)
            .background(on ? Theme.gold : Color.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 14))
            .contentShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .accessibilityLabel(label(item, on: on, n: n))
        .accessibilityIdentifier("item.\(item.rawValue)")
    }

    private func icon(_ item: ItemID) -> some View {
        let name: String
        switch item {
        case .shield: name = "shield"
        case .peek: name = "eye"
        case .roll: name = "arrow.clockwise"
        case .dbl: name = "multiply"
        }
        return Image(systemName: name).appFont(18, .bold)
    }

    private func words(_ item: ItemID, on: Bool, n: Int) -> some View {
        VStack(spacing: 0) {
            Text(verbatim: item.displayName).appFont(14, .bold)
            Text(verbatim: on ? "✓" : "×\(n)").font(Theme.number(14))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func label(_ item: ItemID, on: Bool, n: Int) -> String {
        if on { return String(localized: "\(item.displayName)，已啟用") }
        if item == .shield { return String(localized: "保命符，\(n) 張，自動擋下落空") }
        let hint: String
        switch item {
        case .peek: hint = String(localized: "看會不會落空")
        case .roll: hint = String(localized: "換一組牌")
        default: hint = String(localized: "下一張牌得分加倍")
        }
        return String(localized: "\(item.displayName)，\(n) 個，\(hint)")
    }
}
