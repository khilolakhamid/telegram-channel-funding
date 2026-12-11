# telegram-channel-funding

An iOS prototype of **Funding Goals for Telegram channels**: a channel sets a goal in Grams, subscribers send
money with an optional comment, and the owner follows the progress on the channel page and withdraws on the
**Gram Balance** page.

> **This is a demonstration interface, not the official Telegram app.** It is not affiliated with or endorsed by
> Telegram. It imitates the look of Telegram for iOS (the new profile with glass gift bubbles, iOS 26 sheets) so
> the feature can be judged in a realistic setting. Some materials (stickers, icons, avatar) come from the real
> Telegram app or from the owner — see [Assets](#assets).

The screens are built at 1 : 1 scale from @3x reference screenshots: 393 × 852 pt.

## Features

- **Channel page.** The new Telegram profile look: a dark gradient hero with a faint gem pattern, the avatar, the
  name with an animated emoji status and the verified badge, round glass action buttons, info and manage cards,
  the Posts / Gifts / Media / Links tabs and the posts grid.
- **Glass gift bubbles.** Six soft, wobbly glass bubbles with the channel's gift stickers orbit the avatar
  clockwise, like a carousel seen from the front: big while they pass in front of the name, small behind the
  avatar. The glass bends the scene behind it with a Metal distortion shader (`BubbleLens.metal`).
- **Funding Goal sheet.** Opened from the channel's **more** menu: the goal text, the amount in Grams with the
  animated Gram icon, what the channel will receive (98 %) and the dollar estimate, Allow Comments, who can send
  money (Everybody / Subscribers) and a Thank You Note row.
- **Goal card.** After **Create Goal** the card appears under the header: the goal, the raised and target amounts
  (the raised number has a glossy shine) and a progress bar with a 3D gem at its head. The fill shimmers without
  pauses and sparkle stars drift back from the gem. While money comes in, the fill moves in 0.7 s, the gem grows
  a little and its stars speed up and grow; at rest nothing changes. By design the card disappears once the goal
  is reached, so there is no 100 % state.
- **Gram Balance.** Tapping the goal card opens the balance page: *Balance Available to Withdraw* and *Total Raised
  All Time*, the Withdraw card, and the transaction history with sticky **All Transactions / Incoming / Outgoing**
  tabs. The small title stays in the bar; the balance appears on the right once the page scrolls.
- **Transactions.** Each row has an avatar with the sender's initial on one of four gradients, the title, the
  date and the amount: green with **+** for incoming money, red with **−** for withdrawals. A comment that came with
  the money is shown in a grey field between the title and the date (text and emoji only).
- **Reduce Motion.** Every animation stops or stays on a still frame when *Reduce Motion* is on.

All amounts are placeholders for now: the balance is 0 and 1 Gram ≈ $2,15. `GramTransaction.samples` fills the
history with placeholder rows. Numbers use comma decimals and space grouping (`10 238`, `6,86`).

## Requirements

- Xcode 16 or newer, iOS 17 or newer.
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) to create the Xcode project from `project.yml`.
- One dependency, [lottie-spm](https://github.com/airbnb/lottie-spm) (animated stickers), resolved
  automatically by Swift Package Manager.

## Run it

```bash
brew install xcodegen
xcodegen                       # creates PepeChannel.xcodeproj
open PepeChannel.xcodeproj
```

Choose the **PepeChannel** scheme and run it on an iPhone simulator, or set your Team under
*Signing & Capabilities* to run it on a device.

**Try the feature:** tap **more** → **Funding Goal**, enter a goal and an amount, tap **Create Goal**. Tap
**Send Money** on the card to add 5 Grams and watch the bar fill; tap the card itself to open **Gram Balance**.

Every screen also has a SwiftUI preview (`#Preview`), including the transaction rows with sample data.

## Web preview

`preview/index.html` is a single self-contained page that mirrors the SwiftUI screens with the same sizes,
colours and timings. Open it in a browser. The buttons above the phone create or remove the goal, change the
raised amount, open the menu, show sample transactions and switch the phone frame on and off. Hash flags:
`#bare` (no frame), `#menu`, `#balance`, `#tx`.

The page is generated, so change `preview/build.py`, not the HTML:

```bash
pip install pillow
python3 preview/build.py       # writes preview/index.html
```

When something changes in the Swift code, change it in `build.py` too, so the two stay in sync.

## Project layout

```text
telegram-channel-funding/
├── project.yml                         XcodeGen spec (iOS 17, Lottie)
├── PepeChannel/
│   ├── App/PepeChannelApp.swift          app entry
│   ├── Theme/Theme.swift                 colours, sizes, Color(hex:), baseline / position helpers
│   ├── Models/
│   │   ├── ChannelInfo.swift               what the channel page shows
│   │   ├── FundingGoal.swift               the goal, who can donate, Grams rate and number formatting
│   │   └── GramTransaction.swift           one history entry + sample data
│   ├── Screens/
│   │   ├── ChannelInfo/
│   │   │   ├── ChannelInfoView.swift         the channel page
│   │   │   ├── ProfileHero.swift             dark hero and the orbiting glass bubbles
│   │   │   ├── ChannelComponents.swift       glass buttons, action buttons, manage rows
│   │   │   ├── MoreMenu.swift                the "more" menu with Funding Goal
│   │   │   └── ChannelPostsSection.swift     tabs and the posts grid
│   │   ├── FundingGoal/
│   │   │   ├── FundingGoalSheet.swift        the Funding Goal sheet
│   │   │   ├── FundingGoalCard.swift         the goal card on the channel page
│   │   │   ├── GoalProgressBar.swift         fill, shimmer, gem and sparkle stars
│   │   │   └── GroupedListComponents.swift   section header / footer, field, toggle, checkmark list
│   │   ├── GramBalance/
│   │   │   ├── GramBalanceView.swift         the balance page
│   │   │   ├── BalanceTabs.swift             All / Incoming / Outgoing capsule
│   │   │   └── TransactionRow.swift          row, comment field, initial avatar
│   │   └── Shared/GemIcon.swift            the Gram icon
│   ├── Shaders/BubbleLens.metal          glass refraction of the bubbles
│   └── Resources/
│       ├── Assets.xcassets                 icons (SVG) and photos
│       └── Lottie/                         animated stickers (Lottie JSON)
├── preview/                            web preview: build.py, generated index.html, cropped inputs
├── design/
│   ├── source/                           original design files: icons, stickers (.tgs), photos
│   └── redrawn/                          the Funding Goal menu icon, redrawn as a clean vector
└── .github/workflows/ci.yml            builds the app and the web preview on every push
```

Models hold plain data with no UI. Screens get their data as values and report taps through closures
(`onCreate`, `onSendMoney`, `onMenuAction`), so the demo values can be replaced with real data later without
touching the layout.

## Gram amounts

- `Grams.usdPerGram` (2,15) and `Grams.receiveShare` (98 %) are placeholders until a live rate exists.
- `Grams.format`, `Grams.short` and `Grams.usd` give the Telegram number style: `20`, `20,50`, `~$43,00`.
- The Gram icon (`GemIcon`, sticker `DiamondField`) is used wherever an amount is in Grams. The 3D gem
  (`DiamondProgress`) is used only on the goal progress bar and in the Withdraw card.

## Assets

- `design/source/stickers/`: animated stickers taken from Telegram — the Pepe emoji status, the three Pepe gifts,
  three more Pepes for the hero bubbles, the Gram icon and the 3D gem. They are TGS files (gzip-compressed Lottie
  JSON); the app uses them unpacked in `PepeChannel/Resources/Lottie/` (`gunzip -c sticker.tgs > sticker.json`).
- `design/source/icons/`: interface icons from the owner's Telegram-style mock-ups (action buttons, menu, badge,
  QR, manage rows, sparkle, gem pattern).
- `design/source/photos/`: the channel avatar and the post photo, provided by the owner.
- `design/redrawn/menu-funding-goal.svg`: a clean vector redraw of the owner's target icon for the menu.

These files belong to Telegram and their authors and are used here only to demonstrate the feature.

## Status

A design prototype. Payments, withdrawals and the Thank You Note screen are not connected yet: **Send Money** adds
5 Grams locally so the progress animation can be checked, **Withdraw** has no action, and hiding the card when
the goal is reached is not wired yet. Real transactions can be
passed to `GramBalanceView(transactions:)`.

## License

The source code is released under the [MIT License](LICENSE).
