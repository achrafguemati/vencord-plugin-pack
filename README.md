# Vencord Plugin Pack

A small, reproducible toolkit for running a [Vencord](https://github.com/Vendicated/Vencord) source build with useful client plugins, plus an automatically applied compatibility patch for [Questify](https://github.com/EtorixDev/questify).

Tested with Vencord **v1.15.22** (commit `d2ca11f5`) on Discord **stable**, Windows.

## Included plugins

| Plugin | Type | Source |
|---|---|---|
| FakeDeafen | userplugin | [achrafguemati/vencord-fakedeafen](https://github.com/achrafguemati/vencord-fakedeafen) (based on hyyven) |
| Questify | userplugin | [EtorixDev/questify](https://github.com/EtorixDev/questify) |
| FakeNitro | built-in | Vencord |
| FakeProfileThemes | built-in | Vencord |
| AlwaysTrust | built-in | Vencord |
| Experiments | built-in | Vencord |
| MessageLogger | built-in | Vencord |

- **FakeDeafen** — fake mute/deafen with a user-area button, `Ctrl+Shift+Q`, mic auto-mute that works outside voice channels, a right-click options menu, and a reconnect-safe voice-state patch.
- **Questify** — auto-complete quests, hide quest UI, reorder/restyle quest tiles.
- **FakeNitro** — unlocks Nitro-only emojis, stickers, themes, soundboard, and stream quality locally.
- Built-ins ship with Vencord; just enable them.

Enable everything in **Discord Settings → Vencord → Plugins**, then restart Discord if a plugin asks for it.

## Quick start

Requirements: Git, Node.js 18+, pnpm, Discord stable installed.

```powershell
# 1. Get Vencord next to this repo
git clone https://github.com/Vendicated/Vencord.git
cd Vencord
corepack enable
pnpm install
cd ..
```

```powershell
# 2. Install the userplugins from plugins.json and build Vencord
#    (this also applies the Questify compatibility patch)
.\tools\sync-plugins.ps1 -Build
```

```powershell
# 3. Close Discord, then inject Vencord
cd Vencord
pnpm inject
```

Start Discord and enable the plugins. If your Vencord checkout lives somewhere else, edit `vencordDir` in `plugins.json`.

## Tooling

```powershell
# Show what is installed, patched, built, or missing
.\tools\check-plugins.ps1

# Install anything missing, repair missing patches, then rebuild
.\tools\sync-plugins.ps1 -Build

# Reinstall one plugin from upstream (overwrites local edits, reapplies its patch)
.\tools\sync-plugins.ps1 -Only questify -Update -Build

# Add a new plugin from GitHub (repo root, or -Subdir)
.\tools\add-plugin.ps1 -Name myPlugin -Repo https://github.com/user/repo -Build
```

After a build, fully close and reopen Discord.

## Questify compatibility patch

`patches/questify-vencord-compat.patch` contains the four fixes needed to build Questify against Vencord 1.15.22:

1. `components/shared.tsx` — Card variant `primary` → `normal` (this Vencord has no `primary`).
2. `components/shared.tsx` — `SettingsColorPicker` accepts `disabled` and dims/blocks the picker (the bundled ColorPicker has no `disabled` prop).
3. `settings/restartTracking.ts` — reads `restartNeeded` through a cast (missing from this Vencord's setting type).
4. `utils/audio.ts` — removed the second argument to `findLazy` (this Vencord only accepts the predicate).

`sync-plugins.ps1` applies the patch automatically on install and update, and repairs an existing unpatched checkout. To apply it by hand:

```powershell
cd Vencord\src\userplugins\questify
git apply ..\..\..\..\patches\questify-vencord-compat.patch
```

## Project layout

```
plugins.json                 plugin manifest (repos, patches, built-ins, planned)
tools/sync-plugins.ps1       install/update userplugins, apply patches, build
tools/check-plugins.ps1      health report: installed / patched / built
tools/add-plugin.ps1         add a plugin to the manifest and install it
patches/                     compatibility patches
Vencord/                     local Vencord checkout (gitignored)
```

## Troubleshooting

- **A plugin is missing from Discord** — run `.\tools\check-plugins.ps1`, then `.\tools\sync-plugins.ps1 -Build` and restart Discord. Make sure the plugin is enabled in Vencord settings.
- **FakeDeafen button is missing** — enable "Show the FakeDeafen button" in its settings and restart Discord. The `Ctrl+Shift+Q` keybind works independently.
- **Questify build errors after updating** — `sync-plugins.ps1 -Update` reapplies the patch; if the patch no longer applies, upstream changed and the patch needs updating.
- **Discord updated and Vencord stopped loading** — rebuild and reinject: `.\tools\sync-plugins.ps1 -Build`, then `cd Vencord; pnpm inject`.
- **`pnpm` is not recognized** — run `corepack enable` once, then retry.

## Planned

- **fullSearch** — search beyond Discord's result cap, a local IndexedDB index of messages you have seen, and an optional AI "deep-think" panel over results (OpenAI-compatible endpoint).

## Risks

- Questify's auto-completion can modify how Quest progress is reported. Discord has warned users about this; only enable the automation you are comfortable with.
- FakeDeafen and FakeNitro change what other users see (deafen state, Nitro perks). Use them at your own risk.
- Vencord is a third-party modification; a Discord update can break plugins until the bundle is rebuilt.
- This project is not affiliated with Discord, Vencord, or the plugin authors.

## Credits and license

- [Vencord](https://github.com/Vendicated/Vencord) — GPL-3.0.
- [Questify](https://github.com/EtorixDev/questify) by EtorixDev — GPL-3.0-or-later. The compatibility patch is a derivative and is distributed under the same license.
- [FakeDeafen](https://github.com/hyyven/Vencord-FakeDeafen) by hyyven — original plugin; no license file upstream. The improved fork is at [achrafguemati/vencord-fakedeafen](https://github.com/achrafguemati/vencord-fakedeafen) and is fetched by the sync script, not redistributed here.

This repository is licensed under GPL-3.0; see [LICENSE](LICENSE).
