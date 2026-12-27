//
//  ShareCard.swift
//  BoomOrBonus
//
//  The picture a player shares: 直覺力, the type, the stage grid and the date, 1080 x 1350 (the tallest feed format).
//  Rendered off screen with ImageRenderer. It carries no link (a picture cannot be tapped); the link is in the text
//  that goes with it (ShareText).
//

import SwiftUI
import UniformTypeIdentifiers

struct ShareCard: View {
    let run: RunState
    let skin: Skin

    private var reading: GutReading? { run.gut.flatMap(Gut.read) }
    private var cleared: Int { run.marks.filter { $0 > 0 }.count }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(verbatim: "INTUITION++").font(Theme.number(17)).tracking(0.5)
                Spacer()
                Text(verbatim: DayKey.monthDay(run.day) + " " + (run.mode == .daily
                    ? String(localized: "share.daily", defaultValue: "今日挑戰")
                    : Rules.difficultyName(run.lv)))
                    .font(.system(size: 13, weight: .semibold)).foregroundStyle(Theme.inkMuted)
            }
            Spacer(minLength: 0)
            if let best = run.duel?.best {
                HStack(spacing: 18) {
                    MiniCard(best: best, width: 116)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("落空率 \(Int((best.p * 100).rounded()))%，還是選了").font(.system(size: 15, weight: .bold))
                            .lineLimit(2).minimumScaleFactor(0.7)
                        Text(verbatim: "+" + Fmt.int(best.delta)).font(Theme.number(56)).foregroundStyle(Theme.gold)
                            .lineLimit(1).minimumScaleFactor(0.4)
                    }
                    Spacer(minLength: 0)
                }
                HStack(spacing: 14) {
                    MascotView(mood: reading?.type.mood ?? .happy, size: 82, tint: skin.mascot)
                    VStack(alignment: .leading, spacing: 0) {
                        if let reading {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text("直覺力").font(.system(size: 15, weight: .bold))
                                Text(verbatim: "\(reading.score)").font(Theme.number(44)).foregroundStyle(Theme.gold)
                            }
                            Text(verbatim: reading.type.name).font(Theme.number(18)).lineLimit(1).minimumScaleFactor(0.6)
                        } else {
                            Text("總分").font(.system(size: 15, weight: .bold))
                            Text(verbatim: Fmt.int(run.total)).font(Theme.number(44)).foregroundStyle(Theme.gold)
                                .lineLimit(1).minimumScaleFactor(0.4)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.top, 18)
            } else {
            MascotView(mood: reading?.type.mood ?? (cleared >= Rules.STAGES ? .happy : .idle), size: 132, tint: skin.mascot)
            if let reading {
                Text("直覺力").font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.inkMuted).padding(.top, 6)
                Text(verbatim: "\(reading.score)").font(Theme.number(92)).foregroundStyle(Theme.gold).frame(height: 92)
                Text(verbatim: reading.type.name)
                    .font(Theme.number(25)).lineLimit(1).minimumScaleFactor(0.6)
                Text(verbatim: reading.type.line)
                    .font(.system(size: 14, weight: .medium)).foregroundStyle(Theme.inkMuted)
                    .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8).padding(.top, 5)
            } else {
                Text(verbatim: Fmt.int(run.total)).font(Theme.number(76)).foregroundStyle(Theme.gold)
                    .lineLimit(1).minimumScaleFactor(0.4).padding(.top, 10)
                Text("總分").font(.system(size: 15, weight: .bold)).foregroundStyle(Theme.inkMuted)
            }
            }
            Spacer(minLength: 0)
            HStack(spacing: 6) {
                ForEach(0..<Rules.STAGES, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 7).fill(color(i < run.marks.count ? run.marks[i] : nil)).frame(height: 24)
                }
            }
            Text(run.duel?.best == nil ? "你的直覺，贏得過機率嗎？" : "這一手，你敢跟嗎？")
                .font(.system(size: 14, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7).padding(.top, 14)
        }
        .foregroundStyle(Theme.ink)
        .padding(24)
        .frame(width: 360, height: 450)
        .background(skin.background)
        .environment(\.locale, UILocale.current)
    }

    private func color(_ m: Int?) -> Color {
        switch m {
        case 2: return Theme.gold
        case 1: return Theme.mint
        case 0: return Theme.red
        default: return Color.white.opacity(0.16)
        }
    }

    @MainActor
    static func render(_ run: RunState, skin: Skin) -> UIImage? {
        let r = ImageRenderer(content: ShareCard(run: run, skin: skin))
        r.scale = 3
        r.isOpaque = true
        return r.uiImage
    }
}

/// What ShareLink hands over: the PNG, under a readable file name.
struct ShareImage: Transferable {
    let image: UIImage

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { item in
            guard let data = item.image.pngData() else { throw CocoaError(.fileWriteUnknown) }
            return data
        }
        .suggestedFileName("INTUITION++.png")
    }
}
