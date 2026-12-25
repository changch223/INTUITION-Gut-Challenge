# Release 2.3 (build 5)

What differs from [release-2.2.md](release-2.2.md) and [release-checklist.md](release-checklist.md). The in-app purchase is unchanged and already approved.

## Before submitting

1. The friend page must be live: `web/intuition/` (`index.html`, `card.png`, `icon.png`) at https://changch223.github.io/intuition/ . The app's challenge button sends people there.
2. Game Center leaderboard in App Store Connect: ID `intuition.daily.first`, recurring every day, integer, high to low; names below. Add it to version 2.3.
3. Archive and upload from Xcode (automatic signing registers `CHIA.BoomOrBonus.Widget`, the app group `group.CHIA.BoomOrBonus` and Game Center).

| Locale | Leaderboard name | Unit |
|---|---|---|
| ja | デイリー（1回目の点数） | 点 |
| en-US | Daily (first try) | points |
| zh-Hant | 今日挑戰（第一次） | 分 |
| zh-Hans | 今日挑战（第一次） | 分 |
| ru | Вызов дня (первая попытка) | очк. |

## App Review notes

INTUITION++ is a single player card game. No account or login is needed. The first launch starts in the game itself; the rules and a short tour are behind the ? button.

New in 2.3: "Challenge a friend" on the result screen shares a link to https://changch223.github.io/intuition/ , a free web page with the same card game, where the friend can play the same deck once. The link carries only the deck number and the scores, no personal data. A Home Screen and Lock Screen widget shows whether today's challenge was played. The daily leaderboard uses Game Center and signs in only after the player opens it from the records page.

In-app purchase: "Remove Ads" (intuition.removeads, non-consumable). To find it, tap the ? button on the main screen, then "Themes & no ads". It removes the full-screen and banner ads and opens all five themes. Restore is on the same sheet. Coins in the game are earned by playing only; they cannot be bought.

Ads are from Google AdMob: a banner in the shop and result screens, an interstitial between runs (never in a player's first five runs), and optional rewarded ads (two extra picks, or progress towards a theme). In the EEA / UK a Google UMP consent form can appear at first launch.

There is no betting, no prize and no real money involved.

Notifications are optional: the app asks only after the player taps "Remind me" or "Turn on reminder". Photos: add-only permission is requested by iOS only if the player picks "Save Image" in the share sheet.

## Screenshots

Raw screens: `StoreScreenshotsUITests`. Captions: `StoreFrameTests`. Output: `screenshots/<locale>/1-main.jpg` to `6-themes.jpg`, 1320 x 2868.
