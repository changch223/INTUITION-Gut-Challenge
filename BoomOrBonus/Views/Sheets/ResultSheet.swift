//
//  ResultSheet.swift
//  BoomOrBonus
//
//  02-screens-ux.md §5.2: headline, total, stage marks, unlock note, blessings, the copyable result text
//  the button matrix for both modes (daily rows added in Phase 4) and the record-break note (Phase 6).
//  Banner ads show on this sheet only (02 §12), mocked for now.
//

import SwiftUI

struct ResultSheet: View {
    let run: RunState
    /// The attempt a friend can be challenged with, and its link (nil: nothing to send, e.g. a deck seen before).
    var duel: DuelLog?
    var link: DuelLink?
    let unlock: Int
    let deepest: Int
    var nextAttempt = 1          // 「再挑戰一次（第 N 次）」
    var broken: [(id: RecordID, value: Int)] = []     // records this run broke, with their final values
    var skin = Skin.cobalt
    var gutIsBest = false
    var playStreak = 0
    /// Free play, and today's daily challenge has not been tried yet.
    var dailyWaiting = false
    /// An interstitial just played: offer to remove ads.
    var offersNoAds = false
    let actions: Actions

    @State private var copied = false
    @State private var shareImage: UIImage?

    private var reading: GutReading? { run.abandoned ? nil : run.gut.flatMap(Gut.read) }

    struct Actions {
        var sameDeck: () -> Void = {}
        var newRun: () -> Void = {}
        var endless: () -> Void = {}
        var changeLevel: () -> Void = {}
        var playLevel: (Int) -> Void = { _ in }
        var copy: () -> Void = {}
        var free: () -> Void = {}
        var daily: () -> Void = {}
        var remind: () -> Void = {}
        var noAds: () -> Void = {}
    }

    /// The seven titles by stages cleared (0...6 and beyond).
    private static var tiers: [String] {
        [String(localized: "直覺迷路了"), String(localized: "感覺不太靈"), String(localized: "普通水準"), String(localized: "小有靈感"),
         String(localized: "預感超強"), String(localized: "神準直覺"), String(localized: "歐皇現世")]
    }

    private var cleared: Int { run.marks.filter { $0 > 0 }.count }
    private var firstSix: [Int] { Array(run.marks.prefix(Rules.STAGES)) }
    private var allStretch: Bool { firstSix.count == Rules.STAGES && firstSix.allSatisfy { $0 == 2 } }
    private var stretchCount: Int { firstSix.filter { $0 == 2 }.count }

    private var outcome: String {
        if run.phase == .win { return String(localized: "六關全破") }
        return cleared >= Rules.STAGES ? String(localized: "無盡模式止步第 \(run.stage) 關") : String(localized: "止步第 \(run.stage) 關")
    }

    private var played: Text {
        run.mode == .daily ? Text("今日挑戰第 \(run.attempt) 次") : Text("難度「\(Rules.difficultyName(run.lv))」")
    }

    /// With a 直覺力 card the type below is the verdict, so the headline just says how far the run got;
    /// without one (a replayed deck) the old title by stages cleared is the headline.
    private var headline: Text { reading == nil ? Text(verbatim: outcome) + Text(" · ") + played : played }

    private var title: String {
        let tiers = Self.tiers
        let name = reading == nil ? tiers[min(cleared, tiers.count - 1)] : outcome
        return name + (allStretch ? " · " + String(localized: "全關超標") : "")
    }

    var body: some View {
        // The buttons are pinned under the scrolling summary (like the shop and the rules): they stay on screen
        // when a banner strip takes space on a small screen.
        SheetScaffold {
            list
        } footer: {
            VStack(spacing: 10) { buttons }
        }
        .task { shareImage = ShareCard.render(run, skin: skin) }
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 12) {
            SheetTitle(small: headline, big: Text(verbatim: title))

            if let best = run.duel?.best { BestPickCard(best: best) }

            if let reading {
                GutCard(reading: reading, tint: skin.mascot, isBest: gutIsBest)
            }

            Text(Fmt.int(run.total))
                .font(Theme.number(54))
                .tracking(-1)
                .foregroundStyle(Theme.sheetText)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .accessibilityLabel("總分 \(run.total)")

            marks

            SheetBody(text: summary)
                .accessibilityIdentifier("result.summary")

            // One prompt at most. Right after an interstitial, removing ads is what is on the player's mind.
            if offersNoAds {
                prompt(Text("不想再看到廣告？買一次就好。"), button: Text("去除廣告"), id: "result.noAds", action: actions.noAds)
            } else if dailyWaiting {
                prompt(Text("今日挑戰還沒打。全世界同一副牌，只有第一次會算直覺力。"), button: Text("去挑戰"),
                       id: "result.daily", action: actions.daily)
            } else if run.mode == .daily, !DailyReminder.shared.isOn {
                prompt(playStreak >= 2 ? Text("已經連續挑戰 \(playStreak) 天。明天也提醒你？") : Text("明天會換一副新的牌。要提醒你嗎？"),
                       button: Text("提醒我"), id: "result.remind", action: actions.remind)
            } else if run.mode == .daily, playStreak >= 2 {
                SheetBody(text: Text("🔥 已經連續挑戰 \(playStreak) 天"))
            }

            if let lv = run.newlyUnlockedLevel, run.phase == .win {
                Text("解鎖新難度「\(Rules.difficultyName(lv))」：\(Rules.difficultyDescription(lv))。難度會累加，前面的規則也一起生效。")
                    .appFont(15, .medium)
                    .foregroundStyle(Theme.sheetText)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12).padding(.vertical, 9)
                    .background(Theme.mint.opacity(0.22), in: RoundedRectangle(cornerRadius: 12))
                    .accessibilityIdentifier("result.unlock")
            }

            if !broken.isEmpty { recordNote }

            SheetBody(text: blessingsText)

            HStack(alignment: .top, spacing: 8) {
            Text(verbatim: ShareText.body(run))
                .font(.system(size: 13, design: .monospaced))
                .foregroundStyle(Theme.sheetText)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("result.shareText")
                copyButton
            }
            .padding(.leading, 12).padding(.trailing, 8).padding(.vertical, 9)
            .background(Theme.sheetButton.opacity(0.7), in: RoundedRectangle(cornerRadius: 12))

            if run.phase == .win {
                SheetBody(text: Text("可以帶著金幣、祝福和道具繼續打無盡關卡。無盡關卡沒有終點，每 2 關一個魔王，看能撐到第幾關。"))
            }

            if run.mode == .daily && run.phase != .win {
                SheetBody(text: Text("同一副牌在同樣的位置會發同樣的牌，哪張會落空也一樣。記住這次翻到的結果，下次就能避開。今日挑戰可以無限重打，紀錄會寫你第幾次破關。"))
                    .accessibilityIdentifier("result.dailyHint")
            }
        }
    }

    /// 說明: marks legend, stretch count, endless extras.
    private var summary: Text {
        var t = Text("綠色是過關，金色是超標。前六關超標 \(stretchCount) / \(Rules.STAGES)")
        if cleared > Rules.STAGES { t = t + Text("，無盡關卡多打了 \(cleared - Rules.STAGES) 關") }
        t = t + Text("。")
        if deepest > Rules.STAGES { t = t + Text("無盡最遠紀錄：第 \(deepest + 1) 關。") }
        return t
    }

    // MARK: Buttons (02 §5.2)
    //   win:             [分享] [繼續無盡關卡 (primary)]
    //                    daily: [同一副牌再打] [去自由練習]   free: [挑戰難度「下一級」 或 再來一局] [同一副牌再打]
    //   daily not won:   [分享] [去自由練習]   [再挑戰一次（第 N 次）(primary)]
    //   free not won:    [分享] [換難度] [再來一局]   [同一副牌再打 (primary)]

    /// A one-line nudge with its button.
    private func prompt(_ text: Text, button: Text, id: String, action: @escaping () -> Void) -> some View {
        HStack(spacing: 10) {
            text.appFont(15, .medium).foregroundStyle(Theme.sheetText)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: action) { button.lineLimit(1) }
                .buttonStyle(SheetButtonStyle(height: 38)).frame(width: 104)
                .accessibilityIdentifier(id)
        }
        .padding(.leading, 12).padding(.trailing, 8).padding(.vertical, 8)
        .background(Color(hex: 0xF0F1FA), in: RoundedRectangle(cornerRadius: 12))
    }

    private var copyButton: some View {
        Button {
            copied = true
            actions.copy()
        } label: {
            Image(systemName: copied ? "checkmark" : "doc.on.doc").appFont(15, .semibold)
                .foregroundStyle(Theme.sheetText).frame(width: 44, height: 44)
                .background(Theme.sheetBg, in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(copied ? "已複製" : "複製戰績"))
        .accessibilityIdentifier("result.copy")
    }

    /// The system share sheet with the picture, and the text (with the App Store link) as its message.
    @ViewBuilder
    private func shareButton(iconOnly: Bool = false) -> some View {
        let label = Label { if !iconOnly { Text("分享").lineLimit(1).minimumScaleFactor(0.6) } } icon: { Image(systemName: "square.and.arrow.up") }
        Group {
            if let shareImage {
                ShareLink(item: ShareImage(image: shareImage), message: Text(verbatim: ShareText.make(run, link: link)),
                          preview: SharePreview("INTUITION++", image: Image(uiImage: shareImage))) { label }
            } else {
                ShareLink(item: ShareText.make(run, link: link)) { label }
            }
        }
        .buttonStyle(SheetButtonStyle(height: iconOnly ? 54 : 50))
        .accessibilityLabel("分享圖片")
        .accessibilityIdentifier("result.share")
    }

    // MARK: The friend challenge

    private var dare: String {
        guard let best = duel?.best else {
            return String(localized: "我過了 \(duel?.cleared ?? 0) 關，拿了 \(Fmt.int(duel?.total ?? 0)) 分。同一副牌，換你了。")
        }
        return String(localized: "落空率 \(Int((best.p * 100).rounded()))% 的牌，我選了，中了 +\(Fmt.int(best.delta))。這一手，你敢跟嗎？")
    }

    /// The link itself is what is shared (a chat app may drop the text next to a picture, never the link), with the
    /// dare as its message. The picture has its own small button beside it.
    @ViewBuilder
    private var sendRow: some View {
        if let link {
            HStack(spacing: 8) {
                ShareLink(item: link.url, message: Text(verbatim: "INTUITION++ " + dare)) {
                    Label { Text("向朋友下戰帖").lineLimit(1).minimumScaleFactor(0.6) } icon: { Image(systemName: "paperplane.fill") }
                }
                .buttonStyle(SheetButtonStyle(primary: true, height: 54))
                .accessibilityIdentifier("result.challenge")
                shareButton(iconOnly: true).frame(width: 60)
            }
            .padding(.top, 4)
        }
    }

    /// The other buttons step back when the challenge is there.
    private var mainStyle: SheetButtonStyle { SheetButtonStyle(primary: link == nil) }

    private var freeButton: some View {
        Button("去自由練習", action: actions.free)
            .buttonStyle(SheetButtonStyle())
            .accessibilityIdentifier("result.free")
    }

    @ViewBuilder
    private var buttons: some View {
        sendRow
        if run.phase == .win {
            HStack(spacing: 8) {
                if link == nil { shareButton() }
                Button("繼續無盡關卡", action: actions.endless)
                    .buttonStyle(mainStyle)
                    .accessibilityIdentifier("result.endless")
            }
            .padding(.top, 4)
            HStack(spacing: 8) {
                if run.mode == .daily {
                    Button("同一副牌再打", action: actions.sameDeck)
                        .buttonStyle(SheetButtonStyle())
                        .accessibilityIdentifier("result.retry")
                    freeButton
                } else {
                    let next = run.lv + 1
                    if next < Rules.difficulties.count && next <= unlock {
                        Button { actions.playLevel(next) } label: { Text("挑戰難度「\(Rules.difficultyName(next))」") }
                            .buttonStyle(SheetButtonStyle())
                            .accessibilityIdentifier("result.nextLevel")
                    } else {
                        Button("再來一局", action: actions.newRun)
                            .buttonStyle(SheetButtonStyle())
                            .accessibilityIdentifier("result.new")
                    }
                    Button("同一副牌再打", action: actions.sameDeck)
                        .buttonStyle(SheetButtonStyle())
                        .accessibilityIdentifier("result.retry")
                }
            }
        } else if run.mode == .daily {
            HStack(spacing: 8) {
                if link == nil { shareButton() }
                freeButton
            }
            .padding(.top, 4)
            Button { actions.sameDeck() } label: { Text("再挑戰一次（第 \(nextAttempt) 次）") }
                .buttonStyle(mainStyle)
                .accessibilityIdentifier("result.retry")
        } else {
            HStack(spacing: 8) {
                if link == nil { shareButton() }
                Button("換難度", action: actions.changeLevel)
                    .buttonStyle(SheetButtonStyle())
                    .accessibilityIdentifier("result.changeLevel")
                Button("再來一局", action: actions.newRun)
                    .buttonStyle(SheetButtonStyle())
                    .accessibilityIdentifier("result.new")
            }
            .padding(.top, 4)
            Button("同一副牌再打", action: actions.sameDeck)
                .buttonStyle(mainStyle)
                .accessibilityIdentifier("result.retry")
        }
    }

    /// 02 §5.2: 「這局打破 2 項個人紀錄：最長連中 9、單關最高分 120」, in the gold of the records page.
    private var recordNote: some View {
        let list = Fmt.list(broken.map { $0.id.name + " " + Fmt.int($0.value) })
        return (Text("這局打破 \(broken.count) 項個人紀錄：") + Text(verbatim: list))
            .appFont(15, .semibold)
            .foregroundStyle(Theme.sheetText)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 12).padding(.vertical, 9)
            .background(Theme.gold.opacity(0.28), in: RoundedRectangle(cornerRadius: 12))
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("result.records")
    }

    private var blessingsText: Text {
        let owned = BlessingID.allCases.filter { run.has($0) }
        guard !owned.isEmpty else { return Text("這局沒有買祝福。") }
        let names = Fmt.list(owned.map { run.level($0) > 1 ? "\($0.displayName) ×\(run.level($0))" : $0.displayName })
        return Text("這局帶的祝福：") + Text(verbatim: names)
    }

    /// One cell per stage: green 過 / gold 超 / red 敗, grey for stages not reached (endless extends right).
    private var marks: some View {
        HStack(spacing: 6) {
            ForEach(0..<max(Rules.STAGES, run.marks.count), id: \.self) { i in
                let m: Int? = i < run.marks.count ? run.marks[i] : nil
                Group {
                    switch m {
                    case 2: Text(verbatim: String(localized: "result.mark.stretch", defaultValue: "超"))
                    case 1: Text(verbatim: String(localized: "result.mark.clear", defaultValue: "過"))
                    case 0: Text(verbatim: String(localized: "result.mark.fail", defaultValue: "敗")).foregroundStyle(.white)
                    default: Text(verbatim: "")
                    }
                }
                .font(Theme.number(12))
                .foregroundStyle(Theme.sheetText)
                .frame(maxWidth: .infinity)
                .frame(height: 30)
                .background(markColor(m), in: RoundedRectangle(cornerRadius: 8))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(markSummary)
    }

    private func markColor(_ m: Int?) -> Color {
        switch m {
        case 2: return Theme.gold
        case 1: return Theme.mint
        case 0: return Theme.red
        default: return Theme.sheetButton
        }
    }

    private var markSummary: String {
        let words = run.marks.enumerated().map { i, m in
            m == 2 ? String(localized: "第 \(i + 1) 關超標")
                   : m == 1 ? String(localized: "第 \(i + 1) 關過關") : String(localized: "第 \(i + 1) 關失敗")
        }
        return Fmt.list(words)
    }
}
