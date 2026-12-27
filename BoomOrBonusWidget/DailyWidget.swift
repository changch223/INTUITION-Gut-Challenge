//
//  DailyWidget.swift
//  BoomOrBonusWidget
//
//  "Is today's challenge still waiting, and how long is the streak?" One tap opens it. The app writes the numbers
//  (DailyGlance); the timeline turns the page at local midnight by itself.
//

import SwiftUI
import WidgetKit

struct DayEntry: TimelineEntry {
    let date: Date
    let played: Bool
    let streak: Int
    let cleared: Int

    static func at(_ date: Date, _ g: DailyGlance) -> DayEntry {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = .current
        func key(_ d: Date) -> Int {
            let p = c.dateComponents([.year, .month, .day], from: d)
            return (p.year ?? 0) * 10000 + (p.month ?? 0) * 100 + (p.day ?? 0)
        }
        let s = g.state(on: key(date), yesterday: key(c.date(byAdding: .day, value: -1, to: date) ?? date))
        return DayEntry(date: date, played: s.played, streak: s.streak, cleared: s.played ? g.cleared : 0)
    }
}

struct DayProvider: TimelineProvider {
    func placeholder(in context: Context) -> DayEntry { DayEntry(date: .now, played: false, streak: 4, cleared: 0) }

    func getSnapshot(in context: Context, completion: @escaping (DayEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : .at(.now, .load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DayEntry>) -> Void) {
        let g = DailyGlance.load(), now = Date()
        var c = Calendar(identifier: .gregorian)
        c.timeZone = .current
        // Now and the next two midnights: a missed day ends the streak even if the app is never opened.
        let days = (1...2).compactMap { c.date(byAdding: .day, value: $0, to: c.startOfDay(for: now)) }
        completion(Timeline(entries: ([now] + days).map { .at($0, g) }, policy: .atEnd))
    }
}

struct DailyWidgetView: View {
    let entry: DayEntry
    @Environment(\.widgetFamily) private var family

    private var line: LocalizedStringKey { entry.played ? "今天打完了" : "今日挑戰還在等你" }

    var body: some View {
        switch family {
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: "INTUITION++").font(.headline)
                Text(line).lineLimit(1).minimumScaleFactor(0.7)
                if entry.streak > 0 { Text("連續 \(entry.streak) 天").lineLimit(1).minimumScaleFactor(0.7) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        default:
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    MascotView(mood: entry.played ? .happy : entry.streak > 0 ? .nervous : .idle, size: 56)
                    Spacer(minLength: 4)
                    if entry.streak > 0 {
                        Text("連續 \(entry.streak) 天")
                            .font(.system(size: 14, weight: .heavy, design: .rounded))
                            .multilineTextAlignment(.trailing).minimumScaleFactor(0.7).lineLimit(2)
                    }
                }
                Spacer(minLength: 4)
                Text(line).font(.system(size: 16, weight: .heavy, design: .rounded)).lineLimit(2).minimumScaleFactor(0.7)
                HStack(spacing: 4) {
                    ForEach(0..<6, id: \.self) { i in
                        Capsule().fill(i < entry.cleared ? Color(hex: 0x16D6A3) : .white.opacity(0.28)).frame(height: 7)
                    }
                }
                .padding(.top, 8)
                .accessibilityHidden(true)
            }
            .foregroundStyle(Color(hex: 0xFFFCF2))
        }
    }
}

@main
struct DailyWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "daily", provider: DayProvider()) { entry in
            DailyWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    LinearGradient(colors: [Color(hex: 0x2638DC), Color(hex: 0x131C96)], startPoint: .top, endPoint: .bottom)
                }
                .widgetURL(URL(string: "intuition://daily"))
        }
        .configurationDisplayName(Text("今日挑戰"))
        .description(Text("看今天打了沒，連續幾天。"))
        .supportedFamilies([.systemSmall, .accessoryRectangular])
    }
}
