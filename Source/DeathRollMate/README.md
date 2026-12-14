<div align="center">

# Mortoize's DeathRoll Mate

[![CI](https://github.com/mortoize/DeathRollMate-WOTLK/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/mortoize/DeathRollMate-WOTLK/actions/workflows/ci.yml) [![Release](https://img.shields.io/github/v/release/mortoize/DeathRollMate-WOTLK?label=release&style=flat)](https://github.com/mortoize/DeathRollMate-WOTLK/releases) [![Original WoW 3.3.5a](https://img.shields.io/badge/WoW-3.3.5a-d7b56d?style=flat)](#install-and-update) [![Ten languages](https://img.shields.io/badge/languages-10-76b8e7?style=flat)](#documentation-and-languages)

[![GitHub issues](https://img.shields.io/github/issues/mortoize/DeathRollMate-WOTLK?style=flat)](https://github.com/mortoize/DeathRollMate-WOTLK/issues) [![Buy Me a Coffee](https://img.shields.io/badge/Buy_Me_a_Coffee-support-ffdd00?style=flat&logo=buymeacoffee&logoColor=000)](https://buymeacoffee.com/mortoize)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/branding/logo-dark.png">
  <source media="(prefers-color-scheme: light)" srcset="docs/branding/logo-light.png">
  <img src="docs/branding/logo-light.png" alt="Mortoize&#x27;s DeathRoll Mate logo" width="720">
</picture>

**Organize Death Roll games, invitations and recovery through an ElvUI-integrated game panel.**

[Download](https://github.com/mortoize/DeathRollMate-WOTLK/releases/download/v2.2.2-RC1/DeathRollMate-WOTLK-2.2.2-RC1.zip) · [Documentation](docs/README.md) · [Report an issue](https://github.com/mortoize/DeathRollMate-WOTLK/issues) · [Support development](https://buymeacoffee.com/mortoize)

[Features](#features) · [Quick start](#quick-start) · [Install](#install-and-update) · [Languages](#documentation-and-languages) · [Help](#help-and-support)

</div>

## Features

- Create and join the supported Death Roll game modes.
- Manage invitations and participant state.
- Follow the documented roll and settlement workflow.
- Recover a supported interrupted game from persistent state.
- Configure the panel and read its ten-language in-game guide.

## Quick start

1. Open `/dr` and review the game mode and settings.
2. Create or join a game using the invitation controls.
3. Follow the panel's roll instructions and review settlement yourself.

## Install and update

**Original World of Warcraft 3.3.5a · build 12340 · Interface 30300 · Lua 5.1.**

<!-- installer-download:start -->
**Download the installable RC ZIP:** [DeathRollMate-WOTLK-2.2.2-RC1.zip](https://github.com/mortoize/DeathRollMate-WOTLK/releases/download/v2.2.2-RC1/DeathRollMate-WOTLK-2.2.2-RC1.zip)

Current candidate: **2.2.2-RC1** — RC prerelease. [Release notes and SHA256 checksums](https://github.com/mortoize/DeathRollMate-WOTLK/releases/tag/v2.2.2-RC1). Use the installer ZIP; GitHub's automatic source archive is for development.
<!-- installer-download:end -->

Close WoW completely, extract every addon folder from the ZIP directly into `Interface/AddOns`, enable the addon and its dependencies, then restart the entire client. Keep your own WTF/SavedVariables when updating.

Required dependencies: **ElvUI**. Install their matching original-WotLK versions separately.

<details>
<summary>Included addon folders</summary>

- `DeathRollMate`
- `DeathRollMate_Documentation`

</details>

## Documentation and languages

[English](docs/enUS/README.md) · [Magyar](docs/huHU/README.md) · [Deutsch](docs/deDE/README.md) · [Français](docs/frFR/README.md) · [Español (España)](docs/esES/README.md) · [Español (Latinoamérica)](docs/esMX/README.md) · [Русский](docs/ruRU/README.md) · [한국어](docs/koKR/README.md) · [简体中文](docs/zhCN/README.md) · [繁體中文](docs/zhTW/README.md)

Read the [complete manual index](docs/README.md) for settings, examples and troubleshooting. Fresh installations follow the original client language; enGB uses enUS. A manual selection is saved. Hungarian keeps English WoW names and terminology. Additional language catalogs include machine translation; native-speaker review is welcome. CJK/Hangul content requires suitable in-game font coverage.

Open `/ec` → this addon → **Help** for the menu-based guide, language selector and search. The guide stays inside the native ElvUI configuration tree.

## Integrations

Required: ElvUI. Game state and invitations are managed by the addon; settlement remains a player action. Read the recovery guide before attempting to restore an interrupted game.

## Help and support

[Report a reproducible issue](https://github.com/mortoize/DeathRollMate-WOTLK/issues) with the addon version, steps and a focused Lua error. See [SUPPORT.md](SUPPORT.md) and [CONTRIBUTING.md](CONTRIBUTING.md) for reporting and translation contributions.

If the addons help you, [Buy Me a Coffee](https://buymeacoffee.com/mortoize) supports their development. Donations are optional.

<details>
<summary>For developers: source layout and validation</summary>

Runtime sources are in `Source/`; portable test/build helpers are in `Development/`. See [TESTING.md](TESTING.md), [CHANGELOG.md](CHANGELOG.md) and [the visual identity assets](docs/branding/README.md).

CI checks original Lua 5.1, the explicit TOC/XML/asset manifest and selected behavioral regressions. Its badge shows workflow status; native rendering, combat/taint and server/raid acceptance are separate checks.

</details>

## Credits and licenses

Original Mortoize code, publication tooling and new artwork use MIT. Inherited code, data, fonts, media and bundled libraries retain their own terms. See [LICENSE](LICENSE) and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

<details>
<summary>Historical source documentation (earlier releases)</summary>

DeathRollMate 2.1.2-RC2 — 2026-12-03

RC2 release coordination; runtime behavior remains the validated predecessor behavior.
RC2 package; native client verification is separate. Previous dated notes follow.

# Mortoize's DeathRoll Mate 2.1.0-beta3

Original WoW WotLK 3.3.5a, build 12340, Interface 30300, Lua 5.1. Requires ElvUI; tested offline against the installed WotLK fork 6.09. Development release, 2026-11-29.

Beta3 fixes the supplied screenshot's countdown/main overlap and mixed window content. Auxiliary windows are placed beside the main window when space permits; automatic placement does not overwrite stored coordinates. Native opaque backgrounds and complete window-family levels keep overlapping panels readable on smaller screens. Fonts, colors, section geometry and media assets retain the approved design. Dialogs reflow on profile changes without re-enabling pending actions. The main/countdown labels correctly identify waiting for another player after a valid solo roll.

The beta2 first-open Math.lua:87 fix is retained: all three window parents receive their saved anchor before ElvUI CreateMover reads GetPoint. See AUDIT_HU.md.

## Installation / Frissítés

Close WoW and back up the existing addon and its SavedVariables before upgrading. Extract the ZIP's **DeathRollMate** folder into Interface/AddOns. Preserve the folder name and **DeathRollMateDB**. Enable ElvUI and DeathRoll Mate. The development Source/Package/Development wrapper is not installed into the client.

Bezárt játék mellett készíts mentést az addonról és a meglévő DeathRollMate SavedVariables-ről, majd a ZIP DeathRollMate mappáját másold az Interface/AddOns alá. Az ElvUI kötelező. A WTF-et ne töröld. Ez a kiadás a fejlesztési gyűjteményben készült; nincs automatikusan telepítve az élő játékba.

## Controls / Kezelés

- `/dr`, `/deathroll`: game window. X hides it without canceling the game.
- `/dr config`: native ElvUI settings. Seven external tree pages: Overview, Game rules, Bets and settlement, Communication, Appearance and movers, Diagnostics, Help.
- `/dr help`: embedded HU/EN guide, six chapters and search on the same reader page. An already open /ec remains open.
- `/dr new 1000`, `/dr roll`, `/dr invite`, `/dr join`, `/dr lock`.
- `/dr reset`: confirmed cancel or leave; paid marks are retained.
- `/dr settlement` or `/dr pay`: local payment ledger, eight reusable rows, pages and unpaid filter.
- `/dr restore`: review the saved owner, role, range and ledger before continuing. `/dr discard` asks for confirmation.
- `/dr audit`, `/dr versions`: diagnostics. Memory measurement is explicit in /ec.
- Minimap: **left game, right ElvUI, middle settlement**. Drag changes the minimap angle; a button dock owns the position while docked.

HU/EN language is selected in Overview or Help. Appearance follows the ElvUI profile font and style. Named gold sections and blue focus/selection follow the approved design. Windows use their own native ElvUI movers. Short screens use smaller list viewports and, when needed, a scrolling body; font size is preserved. The minimap asset is a full 32×32 uncompressed RGBA TGA.

## Game rules

**Reverse:** minimum wins; a timed-out player loses and the game ends. **Classic:** minimum or timeout loses and ends the game, including games with more than two players. **Elimination:** minimum or timeout eliminates one player; with at least two survivors, the maximum resets to the starting value and obligations accumulate. The final survivor wins. **Free:** timeout is off.

No countdown runs before the first valid roll. Existing players respect the next player. A new valid manual roller can enter while registration and scope allow it. Closing registration does not reset the turn clock. Followers display expiry and wait for the host; they never declare a loss locally.

Rules are frozen while armed or active, including slash-command aliases. Custom minimum rules are labeled. BetMode labels retain their legacy values; the displayed actual transfer example explains the formula. With six players at 25g, full Elimination creates 15 payments / 375g gross obligations. This is not the final winner's net profit. Combined money is limited to 1000000000 copper.

Invitations do not alter the receiver's rules before acceptance and host approval. State validates the accepted sender, game ID and, for current peers, epoch/revision/event metadata. The closing roll is synchronized before the result; either delivery order is accepted. Repeated or old events cannot reopen a finished game or extend its clock. Grouped hosts also whisper accepted external peers. Resume synchronizes roster counts and bounded history.

Upgrade all addon participants to 2.1.0-beta1 for equivalent behavior. The original DRMATE prefix and legacy fields remain readable; older peers have reduced ordering/recovery guarantees. Manual /roll participants do not need the addon.

## Persistence and limits

Snapshots bind character, realm and optional GUID. Foreign saves are readable but cannot run as the current character. Unambiguous local-host legacy saves require explicit adoption; the original is retained. Malformed/oversized saves remain available without replacing the active game. Recovery preserves current language and appearance. A host resumes with a fresh full timeout and a new epoch; followers explicitly accept or reconnect after their own Restore action.

Settlement is **host/local bookkeeping**, not gold transfer or a synchronized bank. Paid marks persist by stable entry ID. Starting a new game with unpaid current entries asks for confirmation. One previous ledger is retained locally; this is not a full archive. Followers are told that the host keeps the ledger.

Bounds: 50 participants, 50 history entries, 120 audit entries, 50 version peers, 50 pending joins, 128 replay keys and 1250 ledger entries. The UI reuses rows. Idle has no timer OnUpdate. Active timer rendering is throttled to 10Hz, changes text only when needed, and does not redraw whole lists or save a snapshot every tick. Group membership is event-cached.

The original CHAT_MSG_SYSTEM event has no chat-channel metadata. Nearby checks require a known unit token. `/dr test` commands modify the real local session. Sender validation is not cryptographic authentication.

## Validation

768 current offline checks passed: Lua 5.1 domain/transport, native ElvUI/AceGUI/AceConfig functions, original FrameXML scrolling, real popup callbacks across two modeled clients, asset/TOC checks and unchanged currently installed live addon bytes during validation. Includes 73 cold mover checks and 109 window checks for the screenshot coordinates, popup types and resolution/font/scale changes. See TEST_RESULTS.json and AUDIT_HU.md. Earlier reports are historical; beta1 missed the unanchored GetPoint behavior and beta2 had the reported window overlap.

Native C input, font metrics, inherited visibility and pointer behavior are modeled. Actual WoW rendering, caret/pointer feel, taint/combat behavior, real transport, client RAM and FPS still require an in-game acceptance pass. No live deployment or WTF write was performed.

</details>
