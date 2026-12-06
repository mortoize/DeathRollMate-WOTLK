# Changelog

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
