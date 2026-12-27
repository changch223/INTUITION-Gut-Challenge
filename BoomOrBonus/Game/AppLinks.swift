//
//  AppLinks.swift
//  BoomOrBonus
//
//  The addresses the app hands out: the free web page (web/intuition), the review page and the contact mail.
//

import Foundation

enum AppLinks {
    /// The web page has one folder per language, so that the link preview in a chat is in the sender's language.
    /// (The page itself then shows the reader's language.)
    static func playPage(language: String? = Bundle.main.preferredLocalizations.first) -> String {
        let l = language ?? "en"
        let folder: String
        if l.hasPrefix("zh") {
            folder = l.contains("Hans") || l.contains("CN") ? "zh-Hans" : "zh-Hant"
        } else if l.hasPrefix("pt") {
            folder = "pt-BR"
        } else {
            folder = ["ja", "ru", "de", "fr", "es", "ko"].first { l.hasPrefix($0) } ?? "en"
        }
        return "https://changch223.github.io/intuition/\(folder)/"
    }

    /// Opens the App Store's own review form. For the menu button only: the system prompt is ReviewPrompter's.
    static let writeReview = URL(string: "https://apps.apple.com/app/id6744003417?action=write-review")!

    static let supportPage = URL(string: "https://changch223.github.io/")!

    /// A mail with the version already in it (the player sees it and can delete it).
    static func feedbackMail(version: String, system: String) -> URL {
        var c = URLComponents()
        c.scheme = "mailto"
        c.path = "irairappo@gmail.com"
        c.queryItems = [URLQueryItem(name: "subject", value: "INTUITION++ \(version)"),
                        URLQueryItem(name: "body", value: "\n\n---\nINTUITION++ \(version) / iOS \(system)")]
        return c.url!
    }
}
