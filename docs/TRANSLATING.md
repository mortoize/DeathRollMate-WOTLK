# Maintaining documentation and translations

Target original WoW 3.3.5a, build 12340, Interface 30300 and Lua 5.1.

- Edit `messages.json` and the Markdown chapters in each locale directory.
- Keep message IDs, chapter IDs, commands, URLs and printf placeholders stable.
- English is the runtime fallback. Every supported locale is required at build time.
- Preserve authored Hungarian wording and English WoW names such as Warrior, Stormwind and Ranged.
- Use verified original-client translated names elsewhere. Keep unverified proper names in English; native item links and game data retain the client's locale.
- New translations were prepared with build-time machine translation and protected syntax. Native-speaker corrections are welcome. Translation tools, models and caches are not runtime or CI dependencies.
- After editing run `python Development/localization.py`, then `python Development/localization.py --check` and the localization tests listed in `release-manifest.json`.

Markdown is the guide source. The compiler emits the same text into Lua for the EC tree. The reader keeps language, search and content on each page. Search covers all chapters; clearing it returns to the selected chapter. Standalone modules retain their original dependencies.

Never translate SavedVariables keys, communication messages, identifiers or player-authored text to change a display label. UI locale selection must not override GetLocale, global AceLocale dictionaries or collector parsing.

Terminology references: original-client LibBabble Zone/Boss/Inventory/Faction dictionaries (MIT, credited in their source), WeakAuras-WotLK locale data, and the maintained original 3.3.5a item/spell catalogs. The project keeps its original third-party notices and licenses.

Offline tests do not certify live font glyphs, geometry or protected-frame behavior. Those remain separate client acceptance checks. No change in this candidate has been published to GitHub or installed in a live client.
