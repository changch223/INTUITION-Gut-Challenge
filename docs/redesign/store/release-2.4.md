# Release 2.4 (build 6)

2.3 was withdrawn from review on 2026-12-26 and never released, so 2.4 carries everything from 2.3 too, and What's New and the review notes cover both.

What differs from [release-2.3.md](release-2.3.md). Purchase, leaderboard, description and promotional text are unchanged.

## Before submitting

1. The 2.3 version in App Store Connect is renamed to 2.4 and gets build 6; the daily leaderboard goes into the same submission.
2. The web pages must be live before the app: `web/intuition/` with its folders `ja en ru zh-Hans zh-Hant` at https://changch223.github.io/intuition/ . Shared links point to the folder of the app's language. The root page stays for links from 2.3.
3. Store links on the web page are App Store campaign links (`pt=127727878`), campaigns `friend` (challenge link), `share` (shared result), `sns` (add `?s=sns` to a link we post) and `page` (anything else). A campaign shows up in App Store Connect after five installs.

## Store search (2026-12-26, while 2.4 was waiting for review)

New name, subtitle, keywords (5 languages) and categories (Casual + Card, second category Entertainment) are saved in App Store Connect. The new pictures 1 and 2 (captions that say what the game is) are only in `screenshots/` and `screenshots-6.3/`: App Store Connect locks pictures while a version waits for review.

Ranks before, from Apple's public search with the live 2.2 texts. Japan: 直感力 1, 直感 4, 第六感 11, INTUITION 22, 直感 ゲーム 36, 度胸 37, チキンレース 41, 運だめし 142, 2択 148, 勝負 155; not found for 暇つぶし, 運ゲー, 確率, ローグライク, カードゲーム, 脳トレ. US: not found for any checked word (luck game, push your luck, roguelike, ...). Baseline 9/26 to 12/24: 3,300 impressions, 139 page views, 37 first downloads. Check again 3 to 4 weeks after 2.4 is out.

## App Review notes

INTUITION++ is a single player card game. No account or login is needed. The first launch starts in the game itself; the rules and a short tour are behind the ? button.

New in this version: "Challenge a friend" on the result screen shares a link to https://changch223.github.io/intuition/ , a free web page with the same card game, where the friend can play the same deck. A shared result carries a link to the same page. The links carry only the deck number and the scores, no personal data. A Home Screen and Lock Screen widget shows whether today's challenge was played. The daily leaderboard uses Game Center and signs in only after the player opens it from the records page.

The ? menu has two new buttons for everyone: "Write a review" opens the App Store's review form, "Feedback & help" opens a mail to our support address. The rating prompt is Apple's own (requestReview), at most once every 120 days. Nothing is given in return for a review.

In-app purchase: "Remove Ads" (intuition.removeads, non-consumable). To find it, tap the ? button on the main screen, then "Themes & no ads". It removes the full-screen and banner ads and opens all five themes. Restore is on the same sheet. Coins in the game are earned by playing only; they cannot be bought.

Ads are from Google AdMob: a banner in the shop and result screens, an interstitial between runs (never in a player's first five runs), and optional rewarded ads (two extra picks, or progress towards a theme). In the EEA / UK a Google UMP consent form can appear at first launch.

There is no betting, no prize and no real money involved.

Notifications are optional: the app asks only after the player taps "Remind me" or "Turn on reminder". Photos: add-only permission is requested by iOS only if the player picks "Save Image" in the share sheet.
