<div align="center">

# Mortoize's DeathRoll Mate

[![CI](https://github.com/mortoize/DeathRollMate-WOTLK/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/mortoize/DeathRollMate-WOTLK/actions/workflows/ci.yml) [![RC release](https://img.shields.io/github/v/release/mortoize/DeathRollMate-WOTLK?include_prereleases&sort=semver&label=release&style=flat)](https://github.com/mortoize/DeathRollMate-WOTLK/releases) [![Original WoW 3.3.5a](https://img.shields.io/badge/WoW-3.3.5a-d7b56d?style=flat)](#install-and-update) [![Ten languages](https://img.shields.io/badge/languages-10-76b8e7?style=flat)](#documentation-and-languages)

[![GitHub issues](https://img.shields.io/github/issues/mortoize/DeathRollMate-WOTLK?style=flat)](https://github.com/mortoize/DeathRollMate-WOTLK/issues) [![Buy Me a Coffee](https://img.shields.io/badge/Buy_Me_a_Coffee-support-ffdd00?style=flat&logo=buymeacoffee&logoColor=000)](https://buymeacoffee.com/mortoize)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/branding/logo-dark.png">
  <source media="(prefers-color-scheme: light)" srcset="docs/branding/logo-light.png">
  <img src="docs/branding/logo-light.png" alt="Mortoize&#x27;s DeathRoll Mate logo" width="720">
</picture>

**Organize Death Roll games, invitations and recovery through an ElvUI-integrated game panel.**

[Download RC](https://github.com/mortoize/DeathRollMate-WOTLK/releases/download/v2.2.0-RC5/DeathRollMate-WOTLK-2.2.0-RC5.zip) · [Documentation](docs/README.md) · [Report an issue](https://github.com/mortoize/DeathRollMate-WOTLK/issues) · [Support development](https://buymeacoffee.com/mortoize)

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
**Download the installable ZIP:** [DeathRollMate-WOTLK-2.2.0-RC5.zip](https://github.com/mortoize/DeathRollMate-WOTLK/releases/download/v2.2.0-RC5/DeathRollMate-WOTLK-2.2.0-RC5.zip)

Current version: **2.2.0-RC5** — RC prerelease. [Release notes and SHA256 checksums](https://github.com/mortoize/DeathRollMate-WOTLK/releases/tag/v2.2.0-RC5). Use this installer; GitHub's automatic **Source code (zip)** archive is the development checkout.
<!-- installer-download:end -->

Close WoW completely, extract every addon folder from the ZIP directly into `Interface/AddOns`, enable the addon and its dependencies, then restart the entire client. Keep your own WTF/SavedVariables when updating.

Required dependencies: **ElvUI**. Install their matching original-WotLK versions separately.

<details>
<summary>Included addon folders</summary>

- `DeathRollMate`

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

### Local performance RC 2.2.0-RC6

This local candidate is not published to GitHub. Install every folder from the installer ZIP, including the optional `DeathRollMate_Documentation` folder. Help content loads on first reading; chapter names remain available in the ElvUI tree. All ten languages and saved choices are preserved. Keep existing WTF/SavedVariables. A full client restart discovers the added data folders. Offline checks do not replace native client acceptance.
