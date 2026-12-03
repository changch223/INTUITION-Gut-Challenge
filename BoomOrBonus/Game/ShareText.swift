//
//  ShareText.swift
//  BoomOrBonus
//
//  The copyable result text (02-screens-ux.md §5.2, prototype `shareText()`):
//
//    INTUITION++ 11/16 今日挑戰
//    第 3 次挑戰破關 · 總分 682
//    🟩🟨🟩🟩🟨🟩
//
//    #INTUITION
//    https://intuition-gut.site
//
//  🟩 cleared, 🟨 stretch, 🟥 failed, ⬜ not reached (endless stages extend the row).
//
//  The footer is language-neutral on purpose: the same pasted text is shared
//  from all six locales, and the hashtag matches the SNS posts (#INTUITION).
//  The site links onward to the App Store, so a reader can install in one tap.
//

import Foundation

enum ShareText {
    /// Hashtag + site link appended to every shared result, so a pasted
    /// result can turn a reader into an install (02-screens-ux.md §5.2).
    static let footer = "#INTUITION\nhttps://intuition-gut.site"
    static func marksLine(_ marks: [Int]) -> String {
        (0..<max(Rules.STAGES, marks.count)).map { i -> String in
            guard i < marks.count else { return "⬜" }
            switch marks[i] {
            case 2: return "🟨"
            case 1: return "🟩"
            default: return "🟥"
            }
        }.joined()
    }

    static func make(_ run: RunState) -> String {
        let cleared = run.marks.filter { $0 > 0 }.count
        let won = run.marks.count >= Rules.STAGES && DailyRecord.isWin(run.marks)
        let daily = run.mode == .daily

        let head = "INTUITION++ \(DayKey.monthDay(run.day)) "
            + (daily ? String(localized: "share.daily", defaultValue: "今日挑戰")
                     : String(localized: "share.free", defaultValue: "自由練習") + " · " + Rules.difficultyName(run.lv))

        var result: String
        if daily {
            result = won ? String(localized: "第 \(run.attempt) 次挑戰破關")
                         : String(localized: "第 \(run.attempt) 次挑戰，止步第 \(run.stage) 關")
        } else if run.phase == .win {
            result = String(localized: "六關全破")
        } else if cleared >= Rules.STAGES {
            result = String(localized: "無盡模式打到第 \(cleared + 1) 關")
        } else {
            result = String(localized: "止步第 \(run.stage) 關")
        }
        if cleared > Rules.STAGES { result += String(localized: "，無盡 +\(cleared - Rules.STAGES) 關") }
        result += " · " + String(localized: "總分 \(Fmt.int(run.total))")

        return head + "\n" + result + "\n" + marksLine(run.marks) + "\n\n" + Self.footer
    }
}
