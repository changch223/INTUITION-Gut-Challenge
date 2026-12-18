//
//  RenderAssetsTests.swift
//  BoomOrBonusTests
//
//  Writes the app icon and sample share images as PNGs. Skipped unless asked for:
//    TEST_RUNNER_RENDER_DIR=<dir> xcodebuild test ... -only-testing:BoomOrBonusTests/RenderAssetsTests
//  Then copy icon.png over the files in Assets.xcassets/AppIcon.appiconset.
//

import SwiftUI
import XCTest
@testable import BoomOrBonus

@MainActor
final class RenderAssetsTests: XCTestCase {
    func testRenderAssets() throws {
        guard let dir = ProcessInfo.processInfo.environment["RENDER_DIR"] else { throw XCTSkip("only on request") }
        let folder = URL(fileURLWithPath: dir)
        let icon = ImageRenderer(content: AppIconArt())
        icon.scale = 1
        icon.isOpaque = true
        try XCTUnwrap(icon.uiImage?.pngData()).write(to: folder.appendingPathComponent("icon.png"))
        for (name, gut, skin) in [("share-high", "high", Skin.cobalt), ("share-low", "low", .sakura)] {
            var r = GameEngine.newRun(seed: 20261116, lv: 0, mode: .daily, targetMul: Rules.DAILY_TM)
            var h = DebugHooks(); h.stage = gut == "high" ? 6 : 4; h.gut = gut; h.shop = gut == "high"; h.fail = gut == "low"
            r.day = 20261116; r.attempt = 1
            h.apply(to: &r)
            r.marks = gut == "high" ? [1, 2, 1, 2, 1, 1] : [1, 1, 2, 0]
            try XCTUnwrap(ShareCard.render(r, skin: skin)?.pngData()).write(to: folder.appendingPathComponent(name + ".png"))
        }
    }
}
