# Contributing

Target original WoW 3.3.5a/build12340/Interface30300/Lua5.1. Preserve addon directories, saved-data names, ownership, protocols, combat restrictions and component credits. Keep fixes focused and describe reproduction, before/after behavior and actual validation.

Public Git inputs are explicit in publication-manifest.json. Add new source/test files to that list and the matching ignore exceptions. Do not commit raw logs, saved variables, browser profiles, old ZIPs or installed dependencies. Update release-manifest.json when the installer changes.

Run the commands in TESTING.md. A version tag publishes only after CI passes. Never overwrite an existing versioned installer.
