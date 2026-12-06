# Contributing

Target original WoW 3.3.5a/build12340/Interface30300/Lua5.1. Preserve addon directories, saved-data names, ownership, protocols, combat restrictions and component credits. Keep fixes focused and describe reproduction, before/after behavior and actual validation.

Public Git inputs are explicit in publication-manifest.json. Add new source/test files to that list and the matching ignore exceptions. Do not commit raw logs, saved variables, browser profiles, old ZIPs or installed dependencies. Update release-manifest.json when the installer changes.

Run the commands in TESTING.md. A version tag publishes only after CI passes. Never overwrite an existing versioned installer.

Release publication uses a version tag (`v` plus the exact release-manifest version); the normal CI uploads an installer artifact, while the Release workflow attaches permanent ZIP/checksum/build-manifest assets to that tag. RC/beta releases keep their prerelease label. When preparing a new version, update the managed installer-download links in both READMEs to that tag and asset name. Check the public ZIP URL without authentication; do not rely on `releases/latest` while the repository has only prereleases.
