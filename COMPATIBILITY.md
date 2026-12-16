# ElvUI7 candidate compatibility

This feature candidate belongs to cohort **2026.12.16-Mortoize-ElvUI7-RC1**.
It targets original WotLK 3.3.5a (12340 / Interface 30300), Lua 5.1 and LuaJIT.

When using ElvUI, install all three directories from the same Mortoize ElvUI
package: `ElvUI`, `ElvUI_Libraries`, `ElvUI_Options`. Remove the obsolete
`ElvUI_OptionsUI` directory after a complete backup. Required Mortoize API: **1**.
Standalone products retain their standalone behavior.

Pinned source family:

- [ElvUI 7.01, BigTerrick 4f7e28a5](https://github.com/BigTerrick/ElvUI/commit/4f7e28a5a26c5f462e64d339c493cc5fa8229e87)
- [AddOnSkins 1.07, BigTerrick 9e11ca10](https://github.com/BigTerrick/ElvUI_AddOnSkins/commit/9e11ca1097472a1ae058306b474bd3e2505aad6c)
- [Enhanced 1.06, BigTerrick 973e3cd1](https://github.com/BigTerrick/ElvUI_Enhanced/commit/973e3cd1c3f84494aa4feb3265db6369bff98fb7)

Use the candidate cohort together; do not combine arbitrary old plugin ZIPs
with the new core. Exact installer and file SHA256 values are recorded in the
deployment receipt. Native upstream Version fields are retained in forks;
`X-Mortoize-Release` identifies the maintained fork candidate.

Profile conversion retains the first original ElvUI6 snapshot. RoleUISync
retains original templates/states and derives apply views. Its new export payload
uses schema2 (RUI1 transport and Graph1 storage remain unchanged). Older binaries
cannot read those new exports. Before any downgrade, restore the complete matching
addon package and its pre-upgrade WTF backup while the game is closed.

Offline source/installer verification and ingame acceptance are separate.
This is a feature-branch test candidate, not an accepted stable release.
