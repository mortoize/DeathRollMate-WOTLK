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
