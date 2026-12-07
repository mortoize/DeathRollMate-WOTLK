# Languages and the EC guide

The language selector supports English, Deutsch, Français, Español (España), Español (Latinoamérica), Русский, 한국어, 简体中文, 繁體中文 and Magyar. Follow client is the default for a fresh installation. enGB uses enUS. Italian and Portuguese were not original 3.3.5a client locales.

A manual selection persists across logins. Existing English/Hungarian selections migrate. Open /ec and select this addon, then Help. Each chapter has language, search and its text on the same page. Search checks all translated chapters using UTF-8-safe case folding. Clear search to return to the selected chapter. /mguide DeathRollMate opens the same EC guide. Without ElvUI, read this package's Markdown documentation; standalone addons do not require ElvUI for their main function.

Changing UI language does not translate player names, custom messages, server data or item links and does not change the native game locale. Hungarian keeps English WoW terms: Warrior, Stormwind and Ranged. Other locales use verified original-client names where a matching dictionary exists; unknown proper names remain English. Existing Hungarian text is retained. Newly added language text uses machine translation with protected commands and format placeholders; native-speaker review is still useful. Already open runtime windows may require /reload to refresh all captions.

Without ElvUI, select a language with `/mguide DeathRollMate language huHU`. Replace `huHU` with a supported locale code or `auto`. The command changes only the interface language and obeys combat and active-operation guards.
