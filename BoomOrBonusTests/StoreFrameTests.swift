//
//  StoreFrameTests.swift
//  BoomOrBonusTests
//
//  Puts the captions on the App Store screenshots: reads the raw screens of StoreScreenshotsUITests and writes
//  1320 x 2868 PNGs without an alpha channel. Skipped unless asked for:
//    TEST_RUNNER_FRAME_IN=<raw dir> TEST_RUNNER_FRAME_OUT=<dir> xcodebuild test ... -only-testing:BoomOrBonusTests/StoreFrameTests
//

import SwiftUI
import XCTest
@testable import BoomOrBonus

@MainActor
final class StoreFrameTests: XCTestCase {

    private static let shots: [(file: String, skin: Skin, mood: MascotMood)] = [
        ("1-gut", .cobalt, .cool), ("2-main", .sunset, .nervous), ("3-boss", .midnight, .worried),
        ("4-shop", .forest, .happy), ("5-records", .sakura, .amazed), ("6-themes", .cobalt, .happy),
    ]

    private static let captions: [String: [String]] = [
        "en": ["Can your gut\nbeat the odds?", "Play it safe,\nor push your luck?", "Every boss\nbends the rules",
               "Build your\nown style", "Every number has\na next goal", "Play more,\nunlock new looks"],
        "ja": ["あなたの直感は\n確率に勝てる？", "安全にいく？\n思いきって攻める？", "ボスがルールを\nひっくり返す",
               "祝福を集めて\n自分だけの戦い方", "どの記録にも\n次の目標がある", "遊ぶほど増える\n5つのテーマ"],
        "ru": ["Обыграет ли чутьё\nвероятность?", "Наверняка\nили рискнуть?", "Каждый босс\nменяет правила",
               "Соберите\nсвой стиль", "У каждого рекорда\nесть новая цель", "Играйте и\nоткрывайте темы"],
        "zh-Hans": ["你的直觉\n赢得过概率吗？", "稳稳拿分？\n还是拼一把？", "每个魔王\n都会改写规则",
                    "收集祝福\n组出自己的打法", "每个纪录\n都有下一个目标", "越玩越多\n五种主题"],
        "zh-Hant": ["你的直覺\n贏得過機率嗎？", "穩穩拿分？\n還是拚一把？", "每個魔王\n都會改寫規則",
                    "收集祝福\n組出自己的打法", "每個紀錄\n都有下一個目標", "越玩越多\n五種主題"],
        "zh-HK": ["你嘅直覺\n贏唔贏到機率？", "穩穩攞分？\n定係搏一搏？", "每個魔王\n都會改寫規則",
                  "收集祝福\n砌出自己嘅打法", "每個紀錄\n都有下一個目標", "越玩越多\n五種主題"],
    ]

    func testFrameScreenshots() throws {
        let env = ProcessInfo.processInfo.environment
        guard let input = env["FRAME_IN"], let output = env["FRAME_OUT"] else { throw XCTSkip("only on request") }
        for (tag, texts) in Self.captions {
            let folder = URL(fileURLWithPath: output).appendingPathComponent(tag)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            for (shot, caption) in zip(Self.shots, texts) {
                let raw = try XCTUnwrap(UIImage(contentsOfFile: "\(input)/\(tag)/\(shot.file).png"), "\(tag)/\(shot.file)")
                let r = ImageRenderer(content: StoreFrame(caption: caption, language: tag, screen: raw, skin: shot.skin, mood: shot.mood))
                r.scale = 3
                r.isOpaque = true
                let image = try XCTUnwrap(r.cgImage)
                XCTAssertEqual([image.width, image.height], [1320, 2868])
                try XCTUnwrap(UIImage(cgImage: image).pngData()).write(to: folder.appendingPathComponent(shot.file + ".png"))
            }
        }
    }
}

/// 440 x 956 points at 3x = 1320 x 2868.
private struct StoreFrame: View {
    let caption: String
    let language: String
    let screen: UIImage
    let skin: Skin
    let mood: MascotMood

    private let width: CGFloat = 350

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [skin.colors[0].mix(.white, 0.12), skin.colors[1]], startPoint: .top, endPoint: .bottom)
            Text(verbatim: caption)
                .font(.system(size: 43, weight: .heavy, design: .rounded))
                .typesettingLanguage(.init(identifier: language))
                .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.6)
                .foregroundStyle(Theme.ink)
                .frame(width: 408, height: 124)
                .padding(.top, 46)
            Image(uiImage: screen).resizable()
                .frame(width: width, height: width * screen.size.height / screen.size.width)
                .clipShape(RoundedRectangle(cornerRadius: 46))
                .overlay(RoundedRectangle(cornerRadius: 46).stroke(Theme.deepNight, lineWidth: 9))
                .overlay(RoundedRectangle(cornerRadius: 50).stroke(Color.white.opacity(0.28), lineWidth: 1.5).padding(-5))
                .shadow(color: .black.opacity(0.4), radius: 24, y: 14)
                .padding(.top, 206)
            MascotView(mood: mood, size: 118, tint: skin.mascot)
                .rotationEffect(.degrees(-8))
                .shadow(color: .black.opacity(0.35), radius: 10, y: 6)
                .position(x: 62, y: 218)
        }
        .frame(width: 440, height: 956)
        .clipped()
    }
}
