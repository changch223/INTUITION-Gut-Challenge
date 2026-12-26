# Release 2.4 (build 6)

What differs from [release-2.3.md](release-2.3.md). Purchase, leaderboard, pictures and all texts except What's New are unchanged.

## Before submitting

1. 2.3 must be released first: App Store Connect allows one version in progress.
2. The web pages must be live before the app: `web/intuition/` with its folders `ja en ru zh-Hans zh-Hant` at https://changch223.github.io/intuition/ . Shared links point to the folder of the app's language. The root page stays for links from 2.3.
3. Store links on the web page are App Store campaign links (`pt=127727878`), campaigns `friend` (challenge link), `share` (shared result), `sns` (add `?s=sns` to a link we post) and `page` (anything else). A campaign shows up in App Store Connect after five installs.

## App Review notes

INTUITION++ is a single player card game. No account or login is needed.

New in 2.4: a shared result carries a link to https://changch223.github.io/intuition/ , a free web page with the same card game (before, it was the App Store link). The link carries only the deck number and the scores, no personal data. The ? menu has two new buttons for everyone: "Write a review" opens the App Store's review form, "Feedback & help" opens a mail to our support address. The rating prompt is Apple's own (requestReview), at most once every 120 days. Nothing is given in return for a review.

In-app purchase: "Remove Ads" (intuition.removeads, non-consumable). To find it, tap the ? button on the main screen, then "Themes & no ads". It removes the full-screen and banner ads and opens all five themes. Restore is on the same sheet. Coins in the game are earned by playing only; they cannot be bought.

Ads are from Google AdMob: a banner in the shop and result screens, an interstitial between runs (never in a player's first five runs), and optional rewarded ads (two extra picks, or progress towards a theme). In the EEA / UK a Google UMP consent form can appear at first launch.

There is no betting, no prize and no real money involved. The daily leaderboard uses Game Center and signs in only after the player opens it from the records page.
