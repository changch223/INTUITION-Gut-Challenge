# Release 2.5 (build 8)

Build 7 was rejected on 2026-12-30 (guideline 5.1.2(i)): the app showed Google's consent form but never asked through App Tracking Transparency. Build 8 asks with ATT at first launch, after the consent form where one is shown and before any ad is requested. The App Privacy label has to say that data is used for tracking.

Five more languages: German (de), French (fr), Spanish (es), Korean (ko), Portuguese for Brazil (pt-BR). Rules, purchase, ads and privacy label are the same as in [release-2.4.md](release-2.4.md). The translations have not been read by a native speaker.

## Order

1. The web pages with the new folders `de fr es ko pt-BR` must be live before the app: https://changch223.github.io/intuition/ .
2. 2.4 was withdrawn from review on 2026-12-26 and never released (nor was 2.3), so 2.5 carries everything since 2.2; What's New and the review notes cover all of it.
3. The 2.4 version in App Store Connect is renamed to 2.5 and gets build 7. Add six store languages: German, French, Spanish (Spain), Spanish (Mexico), Korean, Portuguese (Brazil). Name, subtitle, keywords, promotional text, description, What's New: `<language>.md`. Pictures (6 per language): `screenshots-6.3/<language>/`; both Spanish stores use the folder `es`.
4. The five older languages: What's New in 2.5, and the new pictures 1 and 2.
5. In-app purchase "Remove Ads": add the display name (up to 30 characters) and description (up to 45) in the new languages:

| Locale | Name | Description |
|---|---|---|
| German | Werbung entfernen | Ohne Werbung, mit allen Designs |
| French | Sans pub | Sans publicité, avec tous les thèmes |
| Spanish (Spain, Mexico) | Quitar anuncios | Sin anuncios y con todos los temas |
| Korean | 광고 제거 | 광고 없이, 모든 테마 열림 |
| Portuguese (Brazil) | Remover anúncios | Sem anúncios e com todos os temas |

6. Review notes below, then submit. Release: automatic.

## Store search

The words with room are the ones around intuition (the first ten results have almost no ratings); "card game", "offline games" and "roguelike" are held by large games in every country, so they are only supporting words. No gambling words. Spanish has two keyword sets (Spain and Mexico).

Ranks on 2026-12-26 with the live 2.2 texts (public search): Germany "intuition" 67; France "intuition" 71; not found for the other checked words in Germany, France, Mexico, Brazil and Korea. Check again 3 to 4 weeks after 2.5 is out.

## App Review notes

INTUITION++ is a single player card game. No account or login is needed. The first launch starts in the game itself; the rules and a short tour are behind the ? button.

New in this version: the app, the widget and the web page are now also in German, French, Spanish, Korean and Brazilian Portuguese. The rules are the same as in the released 2.2.

Also new since 2.2: every screen was redrawn. "Challenge a friend" on the result screen shares a link to https://changch223.github.io/intuition/ , a free web page with the same card game, where the friend can play the same deck. A shared result carries a link to the same page. The links carry only the deck number and the scores, no personal data. A Home Screen and Lock Screen widget shows whether today's challenge was played. The daily leaderboard uses Game Center and signs in only after the player opens it from the records page.

The ? menu has two buttons for everyone: "Write a review" opens the App Store's review form, "Feedback & help" opens a mail to our support address. The rating prompt is Apple's own (requestReview), at most once every 120 days. Nothing is given in return for a review.

In-app purchase: "Remove Ads" (intuition.removeads, non-consumable). To find it, tap the ? button on the main screen, then "Themes & no ads". It removes the full-screen and banner ads and opens all five themes. Restore is on the same sheet. Coins in the game are earned by playing only; they cannot be bought.

Tracking permission (new in build 8): the App Tracking Transparency request appears at the first launch, on the main game screen, a few seconds after the app opens and without any tap. No ad is requested before the user has answered it. If the user chooses "Ask App Not to Track", the app does not get the advertising identifier and the game works the same. iOS shows the request only once per installation: to see it again, delete the app and install it again.

Regional difference: in the EEA, the UK and Switzerland only, Google's consent form (required there by GDPR) is shown first, and the App Tracking Transparency request follows as soon as it is closed. The form does not replace the App Tracking Transparency request. In all other regions the App Tracking Transparency request is the only one shown at launch. The attached video shows the first launch in Europe.

Ads are from Google AdMob: a banner in the shop and result screens, an interstitial between runs (never in a player's first five runs), and optional rewarded ads (two extra picks, or progress towards a theme).

There is no betting, no prize and no real money involved.

Notifications are optional: the app asks only after the player taps "Remind me" or "Turn on reminder". Photos: add-only permission is requested by iOS only if the player picks "Save Image" in the share sheet.
