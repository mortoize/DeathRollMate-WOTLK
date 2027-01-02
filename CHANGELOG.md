## 2.2.5 — 2027-01-02

- Stable release based on 2.2.5-RC1. Includes the tested addon behavior with updated version metadata and installation links.

## 2.2.4-RC1 - 2026-12-17

## 2.2.5-RC1 — 2026-12-26

- Repair audited Hungarian authoring text; preserve original English game names, technical tokens and user/native data.
- Verify actual locale routes in Lua 5.1 and LuaJIT; reject stale reviewed translations and invalid extraction bindings where a catalog is used.
- Native rendering and live raid/server acceptance remain separate.

- Adapt EC navigation and topic pages to ElvUI 7; retain setting owners and operational controls.
- Reviewed core: 2026.12.17-Mortoize-RC4; capability-based fallback. Native acceptance pending.

## 2.2.3-RC1

ElvUI7 cohort adapters and compatibility documentation. Ingame acceptance pending.

## 2.2.2-RC1 - 2026-12-14

Adds mandatory Lua 5.1 and LuaJIT 2.1 compiler checks for installer Lua and inline XML scripts, with separate per-function constant budgets and required compiler backends. Existing gameplay behavior, data ownership and runtime compatibility contracts are preserved. This release carries the accepted compatibility task's build safeguards; no new native raid/server or quantitative performance acceptance is claimed.

## 2.2.1 - 2026-12-09

Stable release of the latest maintained 2.2.0-RC8 candidate, with audited documentation and installer metadata. Original-WotLK APIs, storage ownership, protocols and optional capability contracts are preserved; addon release labels may differ. Required interoperability and product regressions are rerun for this release. Native server/raid/render acceptance is documented separately.

## 2.2.0-RC8 (local candidate)

Unified product display colors in configuration, runtime headings and addon labels; preserve original names, locales and profile fonts.

Validation: portable Lua 5.1 and product CI; native-client rendering remains separate.

## 2.2.0-RC7 — 2026-12-09 (local RC)

Hungarian terminology and help corrections; preserve English WoW terms and multilingual aliases. Bound addon-owned button captions without changing the profile font. Existing gameplay/data/protocol contracts remain unchanged. Offline checks and native-client acceptance are separate.

## 2.2.0-RC6 - 2026-12-07 (local, unpublished)

Bounded, deduplicated reconnect roster/history streams; target/session/epoch/revision checks, packet and byte windows without catch-up; deadlines encoded at actual send time. Existing control-message protocol remains compatible.

Cold startup retains help chapter metadata; complete help bodies load on first read from an optional addon. All ten languages, saved choices, search and EC help remain supported. Message tables instantiate only on first access per locale. Keep all installer folders together.

## 2.2.0-RC3 — local locale display fix

## 2.2.0-RC5 — 2026-12-07

README and visual identity RC for original WoW 3.3.5a.

- Product-specific gold/blue logo and wordmark, with light/dark artwork and local PNG/SVG assets.
- Centered README header with live CI, prerelease version, client, language, issue and support badges.
- Short features and quick start, direct installer links, ten-language manual navigation and collapsible folder/developer details.
- Existing original screenshots, accepted emblems and upstream credits are retained. The complete logo assets accompany the installable documentation.

This is an RC prerelease. This revision changes documentation, artwork and release-version metadata; gameplay behavior, saved-data schemas and integration ownership are unchanged. Existing localization and searchable EC help are retained. No additional native-client acceptance or live installation is claimed.


## 2.2.0-RC4 — 2026-12-07

Documentation and localization RC for original WoW 3.3.5a.

- Ten selectable UI/help languages: enUS, deDE, frFR, esES, esMX, ruRU, koKR, zhCN, zhTW and huHU; enGB uses enUS. New installations follow the client language and manual choices persist.
- Complete Markdown manuals and chapter-based help inside the native ElvUI /ec tree, with a language selector and cross-chapter search.
- Language names follow the selected UI language and include stable locale codes. This avoids foreign-script-only labels in the selector.
- Addon identities remain unchanged in every language. Hungarian retains English WoW names and established game terminology.
- Buy Me a Coffee support link in the documentation and generated in-game guide: https://buymeacoffee.com/mortoize.
- Existing character/guild data, native client locale, user font settings and integration ownership are preserved. No new automatic financial action is introduced.

This remains an RC prerelease. Additional language catalogs contain machine translation and welcome native-speaker review. Asian-language content requires appropriate font coverage; readable language labels alone do not provide CJK/Hangul glyphs. Native renderer/combat/server acceptance is separate from offline CI. Close WoW, back up your own SavedVariables, install every addon folder from the ZIP, and restart the entire client. Do not copy someone else's WTF files.


Language names follow the selected UI language and include ASCII locale IDs. Addon names and colored version headers retain their original English identity in every locale. No font/profile, GetLocale, protocol or SavedVariables change.

## 2.2.0-RC2 — local documentation packaging

Bundle all public root Markdown referenced by the manual. Repository source/license links remain usable from the installer. Previous unpublished candidate archives are retained. Runtime behavior is unchanged.

# Changelog

## 2.2.0-RC1 — local, unpublished

- Added all original WotLK client locales plus Hungarian, automatic client matching and manual selection.
- Added complete multilingual Markdown guides and EC chapter/search readers.
- Kept native data, player text, original dependencies and English WoW terminology in Hungarian.
- Offline verification and local packages only; no GitHub publication or live deployment.

## 2.1.2-RC3 — 2026-12-06

Publication packaging release: documented source, explicit installer manifest, component notices, portable regression checks and automatic prereleases. Existing gameplay behavior and saved-data ownership are preserved.

# Changelog

## 2.1.2-RC2 — 2026-12-03

RC2 release coordination; runtime behavior remains the validated predecessor behavior. Package: `Mortoizes_DeathrollMate_v2.1.2-RC2.zip`. Validation and release proof: `_Knowledge/RC2Repairs_20261203/REPORT_HU.md` in the canonical collection. This RC2 package is not automatically deployed. Earlier dated reports below retain their original scope.

## 2.1.1-RC1 — 2026-11-30

RC1 promotion after the user reported successful client testing of 2.1.0-beta4. New patch version and package; runtime behavior unchanged. Version identifiers and current release documentation updated. No live deployment; previous versioned archives preserved.

## 2.1.0-beta3 — 2026-11-29

- Reproduced the supplied screenshot with its saved TOP anchors. Auxiliary windows now avoid the visible main window where space permits. Automatic display placement preserves stored preferences; dragging and native movers retain ownership.
- Runtime windows use opaque native ElvUI Default backgrounds and coherent child frame levels. Opening or clicking a window brings its whole family forward; dialogs and player menus have their own higher strata. Native nudge controls remain above runtime windows. Small-screen overlap stays readable.
- Main/countdown now correctly say Waiting for another player after a valid solo roll. Open dialogs reflow on profile/font changes while preserving status, checkboxes and disabled actions; text is measured at its natural height.
- Added 109 window checks covering beta2 reproduction, all dialog kinds, screenshot coordinates, 24 resolution/font/scale combinations, mover interaction, visibility changes and preference preservation. Full current suite: 768 offline checks. No gameplay, protocol, media asset, dependency, live install or WTF changes.

## 2.1.0-beta2 — 2026-11-29

- Fixed the reported first-open crash in ElvUI 6.09 Math.lua:87. Lazily created game/countdown/settlement windows receive their persisted anchor before CreateMover reads the parent GetPoint. Unprotected window placement also works while mover registration is deferred for startup/combat.
- Corrected the native test primitive: an unanchored frame returns no point. The full installed Math.lua now runs alongside the original Movers.lua. Beta1 reproduces the exact nil Round error for all three windows; 73 targeted checks cover the fix, saved coordinates, stale profile positions and deferred registration.
- Design, runtime UI assets and gameplay/communication logic are unchanged. 659 current offline checks passed. No live deployment, ElvUI edit or WTF write was performed; beta2 in-game confirmation remains pending.

## 2.1.0-beta1 — 2026-11-29

- Implemented the approved DeathRoll Mate screens with native ElvUI styling, profile fonts, named gold sections, blue input focus, native movers and the full 32px family launcher.
- Replaced the separate help window with seven native settings pages and an embedded bilingual six-chapter reader/search.
- Fixed terminal roll ordering, stale/repeated events, grouped-host external whispers, request expiry, Classic/Elimination timeouts, snapshot ownership/bounds, legacy migration, aliases, admin survivor handling and total money validation.
- Added explicit host resume/follower reconnection with epoch metadata, roster counts and bounded history synchronization. Paid marks survive recovery; one previous local ledger is retained.
- Preserved technical folder, SavedVariables, DRMATE prefix, slash commands and RoleUISync settings/coordinates. Original 2.0.0-beta1 package remains unchanged.
- 586 offline checks passed; no live deployment or WTF writes. Native rendering, pointer/caret, taint, real transport and FPS remain in-game acceptance items.

## 2026-11-24 — Development source migration

- Established the GitHub-ready source repository from the current `2.0.0-beta1` working tree.
- Added repository documentation, Git ignore/attribute rules and editor defaults.
- Preserved runtime source bytes, assets, original release notes and existing attribution.
- No addon release or runtime change was made by this migration.

Earlier release history remains in the original documentation under `Source/`.

## 2026-11-24 — Tests included

Moved existing development tests and helpers beside Source, retained compatibility paths, documented prerequisites and excluded large local-only research inputs from Git.

## 2.1.0-beta4 — 2026-11-30

Collection audit repairs and install-only runtime packaging. Data ownership and prior archives preserved; see the collection repair report for exact behavior and verification.
