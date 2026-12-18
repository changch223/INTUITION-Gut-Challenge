# Release 2.2 (build 3)

What differs from [release-checklist.md](release-checklist.md), which stays valid for AdMob, privacy and device checks.

## In-app purchase

| | |
|---|---|
| Type | Non-Consumable |
| Product ID | `intuition.removeads` |
| Reference name | Remove Ads |
| Price | JPY 500 |
| Family Sharing | off |
| Review screenshot | the themes sheet (? button, then "Themes & no ads") |

| Locale | Display name (max 30) | Description (max 45) |
|---|---|---|
| ja | 広告オフ | 全画面・バナー広告を消し、全テーマを解放します |
| en-US | Remove Ads | No full-screen or banner ads, plus all themes |
| zh-Hant | 去除廣告 | 不再出現全螢幕與橫幅廣告，並解鎖全部主題 |
| zh-Hans | 去除广告 | 不再出现全屏与横幅广告，并解锁全部主题 |
| ru | Без рекламы | Без баннеров и полноэкранной рекламы + темы |

No coin packs: coins buy blessings, so selling them would sell wins and make the shared daily deck unfair.

## App Review notes

INTUITION++ is a single player card game. No account or login is needed. The first launch shows a three-step tutorial.

In-app purchase: "Remove Ads" (intuition.removeads, non-consumable). To find it, tap the ? button on the main screen, then "Themes & no ads". It removes the full-screen and banner ads and opens all five themes. Restore is on the same sheet. Coins in the game are earned by playing only; they cannot be bought.

Ads are from Google AdMob: a banner in the shop and result screens, an interstitial between runs (never in a player's first five runs), and optional rewarded ads (two extra picks, or progress towards a theme). In the EEA / UK a Google UMP consent form can appear at first launch.

The "Gut Score" compares the player's draws with the odds printed on the cards, for entertainment. There is no betting, no prize and no real money involved.

Notifications are optional: the app asks only after the player taps "Remind me" (result screen) or "Turn on reminder" (? panel).

Photos: the app never reads the photo library. Add-only permission is requested by iOS only if the player picks "Save Image" in the share sheet.

## Screenshots

Raw screens: `StoreScreenshotsUITests` on an iPhone 17 Pro Max simulator. Captions: `StoreFrameTests`. Output: `screenshots/<locale>/1-gut.jpg` to `6-themes.jpg`, 1320 x 2868 (converted to JPEG, quality 93).
