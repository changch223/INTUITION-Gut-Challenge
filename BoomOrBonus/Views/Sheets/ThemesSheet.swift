//
//  ThemesSheet.swift
//  BoomOrBonus
//
//  The skins and the one purchase of the game (去除廣告 + every skin). Opened from the rules panel, and from the
//  result sheet right after an interstitial, which is when removing ads is on the player's mind.
//

import SwiftUI

struct ThemesSheet: View {
    let chosen: Skin
    let unlocked: (Skin) -> Bool
    let views: (Skin) -> Int
    let adReady: Bool
    let choose: (Skin) -> Void
    let watchAd: (Skin) -> Void
    let close: () -> Void

    var body: some View {
        SheetScaffold {
            VStack(alignment: .leading, spacing: 10) {
                SheetTitle(small: Text("INTUITION++"), big: Text("主題"))
                    .accessibilityIdentifier("themes.title")
                PlusOffer()
                ForEach(Skin.allCases) { row($0) }
                SheetBody(text: Text("主題只改變外觀，不影響機率和今日挑戰。"))
            }
        } footer: {
            Button(action: close) { Text("返回") }
                .buttonStyle(SheetButtonStyle(primary: true, height: 46))
                .accessibilityIdentifier("themes.close")
        }
    }

    private func row(_ skin: Skin) -> some View {
        let open = unlocked(skin)
        return HStack(spacing: 12) {
            MascotView(mood: skin == chosen ? .happy : .idle, size: 44, tint: skin.mascot)
                .padding(5)
                .background(skin.background, in: RoundedRectangle(cornerRadius: 13))
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: skin.name).font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.sheetText)
                Text(verbatim: open ? String(localized: "已解鎖") : skin.goal)
                    .font(.system(size: 12.5)).foregroundStyle(Theme.sheetMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            if skin == chosen {
                Image(systemName: "checkmark.circle.fill").font(.system(size: 24)).foregroundStyle(Theme.sheetPrimary)
                    .padding(.trailing, 8)
                    .accessibilityLabel(Text(verbatim: Fmt.join([skin.name, String(localized: "使用中")])))
            } else if open {
                Button { choose(skin) } label: { Text("使用") }
                    .buttonStyle(SheetButtonStyle(primary: true, height: 38)).frame(width: 92)
                    .accessibilityLabel(Text(verbatim: Fmt.join([skin.name, String(localized: "使用")])))
                    .accessibilityIdentifier("themes.use.\(skin.rawValue)")
            } else {
                Button { watchAd(skin) } label: {
                    Label { Text(verbatim: "\(views(skin)) / \(SkinStore.adsNeeded)") } icon: { Image(systemName: "play.rectangle.fill") }
                }
                .buttonStyle(SheetButtonStyle(height: 38)).frame(width: 92)
                .disabled(!adReady).opacity(adReady ? 1 : 0.45)
                .accessibilityLabel(Text(verbatim: Fmt.join([skin.name, String(localized: "看廣告解鎖，\(views(skin)) / \(SkinStore.adsNeeded)")])))
                .accessibilityIdentifier("themes.ad.\(skin.rawValue)")
            }
        }
        .padding(8)
        .background(Color(hex: 0xF0F1FA), in: RoundedRectangle(cornerRadius: 16))
    }
}

/// The remove-ads purchase (one non-consumable, bought once). The price comes from StoreKit; if the product
/// cannot be loaded the button becomes 「再試一次」. Restore is always available, as App Review asks.
struct PlusOffer: View {
    @ObservedObject private var purchases = PurchaseManager.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("去除廣告＋全部主題").font(.system(size: 16, weight: .bold)).foregroundStyle(Theme.sheetText)
            if purchases.adsRemoved {
                SheetBody(text: Text("已購買。謝謝你的支持！")).accessibilityIdentifier("store.done")
            } else {
                SheetBody(text: Text("買一次，永久有效。全螢幕廣告和橫幅廣告都會消失，所有主題立刻解鎖。看廣告續關仍然可以自己選。"))
                HStack(spacing: 8) {
                    Button { Task { await purchases.buyOrReload() } } label: {
                        if let price = purchases.product?.displayPrice { Text("購買 \(price)") }
                        else if purchases.notice == .storeUnreachable { Text("再試一次") }
                        else { Text("購買") }
                    }
                    .buttonStyle(SheetButtonStyle(primary: true, height: 42))
                    .disabled(purchases.busy)
                    .opacity(purchases.busy ? 0.5 : 1)
                    .accessibilityIdentifier("store.buy")
                    Button { Task { await purchases.restore() } } label: { Text("恢復購買") }
                        .buttonStyle(SheetButtonStyle(height: 42))
                        .disabled(purchases.busy)
                        .accessibilityIdentifier("store.restore")
                }
                if let notice = purchases.notice {
                    SheetBody(text: Text(verbatim: notice.text)).accessibilityIdentifier("store.notice")
                }
            }
        }
        .padding(12)
        .background(Theme.gold.opacity(0.22), in: RoundedRectangle(cornerRadius: 16))
        .task { await purchases.offerAppeared() }
        .onChange(of: purchases.notice) { _, notice in
            if let notice { AccessibilityNotification.Announcement(notice.text).post() }
        }
    }
}
