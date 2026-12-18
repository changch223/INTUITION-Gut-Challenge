//
//  GutDisplay.swift
//  BoomOrBonus
//
//  Names and one-line readings of the nine 直覺類型 (three styles x three lucks).
//

import Foundation

extension GutType {
    var name: String {
        switch (style, luck) {
        case (.careful, .high): return String(localized: "靜水先知")
        case (.careful, .mid): return String(localized: "石橋工程師")
        case (.careful, .low): return String(localized: "踩雷安全員")
        case (.balanced, .high): return String(localized: "第六感本尊")
        case (.balanced, .mid): return String(localized: "冷靜觀察家")
        case (.balanced, .low): return String(localized: "命運的考生")
        case (.bold, .high): return String(localized: "天選勝負師")
        case (.bold, .mid): return String(localized: "火藥味冒險家")
        case (.bold, .low): return String(localized: "爆炸藝術家")
        }
    }

    var line: String {
        switch (style, luck) {
        case (.careful, .high): return String(localized: "不冒進，但每一步都踩對。")
        case (.careful, .mid): return String(localized: "先敲三下再過橋，穩穩走到最後。")
        case (.careful, .low): return String(localized: "明明選了安全的牌，炸彈還是找上門。")
        case (.balanced, .high): return String(localized: "該衝就衝，該收就收，準得嚇人。")
        case (.balanced, .mid): return String(localized: "你和機率打成平手。")
        case (.balanced, .low): return String(localized: "判斷沒有錯，只是今天運氣不站你這邊。")
        case (.bold, .high): return String(localized: "專挑危險的牌，偏偏就是不爆。")
        case (.bold, .mid): return String(localized: "有中有爆，反正就是要刺激。")
        case (.bold, .low): return String(localized: "今晚的煙火，全部由你贊助。")
        }
    }

    /// The mascot's face on the result card and the share image.
    var mood: MascotMood {
        switch luck {
        case .high: return style == .bold ? .cool : .happy
        case .mid: return .idle
        case .low: return style == .bold ? .boom : .worried
        }
    }
}
