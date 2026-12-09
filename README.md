# Vencord Plugin Pack

A small, reproducible toolkit for running a [Vencord](https://github.com/Vendicated/Vencord) source build with useful client plugins, plus an automatically applied compatibility patch for [Questify](https://github.com/EtorixDev/questify) and a maintained, hardened version of [SoundboardToVoice](https://github.com/achrafguemati/SoundboardToVoice).

Tested with Vencord **v1.15.22** (commit `d2ca11f5`) on Discord **stable**, Windows.

## Download

[![Download ZIP](https://img.shields.io/badge/Download_ZIP-2ea44f?style=for-the-badge&logo=github&logoColor=white)](https://github.com/achrafguemati/vencord-plugin-pack/archive/HEAD.zip)

Click the button, extract the ZIP anywhere, then run `install.bat`.

## How to run (Windows)

1. Download and extract the ZIP.
2. Double-click `install.bat` to install every plugin. For one plugin, open a terminal in the folder and run `install.bat questify` (also `fakeDeafen`, `soundboardToVoice`). It clones Vencord next to the pack if needed and applies the Questify patch automatically.
3. Confirm when it asks to close Discord. It builds, injects Vencord, and restarts Discord.
4. Open **Discord Settings → Vencord → Plugins** and enable what you want.

Requirements: Windows 10/11, Git, Node.js 18+, Discord stable. pnpm is enabled automatically through corepack.

Advanced: add `-NoInject` to skip injection, or `-VencordDir <path>` to use an existing Vencord checkout.

## Included plugins

| Plugin | Type | Source |
|---|---|---|
| FakeDeafen | userplugin | [achrafguemati/vencord-fakedeafen](https://github.com/achrafguemati/vencord-fakedeafen) |
| Questify | userplugin | [EtorixDev/questify](https://github.com/EtorixDev/questify) |
| SoundboardToVoice | userplugin | [achrafguemati/SoundboardToVoice](https://github.com/achrafguemati/SoundboardToVoice) |
| FakeNitro | built-in | Vencord |
| FakeProfileThemes | built-in | Vencord |
| AlwaysTrust | built-in | Vencord |
| Experiments | built-in | Vencord |
| MessageLogger | built-in | Vencord |

- **FakeDeafen** — fake mute/deafen with a user-area button, `Ctrl+Shift+Q`, mic auto-mute that works outside voice channels, a right-click options menu, and a reconnect-safe voice-state patch.
- **Questify** — auto-complete quests, hide quest UI, reorder/restyle quest tiles.
- **SoundboardToVoice** - plays soundboard sounds through your microphone, so everyone in the call hears them without Nitro or the Use Soundboard permission. This version is updated for the current Discord build, removes synced usage tracking, caches decoded audio, hides the picker's Nitro padlocks and upsell banner, and improves error handling. On Discord Desktop it switches voice to the WebRTC engine; keep **Force WebRTC** on and restart after enabling.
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

## SoundboardToVoice

The pack installs [achrafguemati/SoundboardToVoice](https://github.com/achrafguemati/SoundboardToVoice), a standalone plugin. It contains the current Discord compatibility fixes, so no patch is applied on install:

1. `patches.ts` — `fetchDave` matches the current minified helper so DAVE encryption is still loaded on the WebRTC engine.
2. `patches.ts` — `canUseSoundboardEverywhere` targets the new standalone minified function for the Nitro unlock.
3. `patches.ts` — UI patches remove per-server padlocks, the locked-sound count, and the picker's "join sounds with Nitro" banner.
4. `index.ts` — no longer dispatches `SOUNDBOARD_TRACK_USAGE`, so played sounds are not added to Discord's synced "frequently used" data.
5. `index.ts` — decoded audio is cached for instant replays; errors, audio cleanup, and conflict detection were tightened.

The plugin ships its own checker. Run it after a Discord update:

```powershell
cd Vencord\src\userplugins\soundboardToVoice
node tools\check-patches.mjs
```

The plugin's README documents how the audio path works and the remaining detection limits: it never calls Discord's soundboard send endpoints or sends messages, and what other users receive is normal outgoing microphone audio. Vencord itself is still detectable in general.

## Project layout

```
install.bat                  one-click Windows installer (all plugins or one)
plugins.json                 plugin manifest (repos, patches, built-ins, planned)
tools/install-pack.ps1       installer implementation used by install.bat
tools/sync-plugins.ps1       install/update userplugins, apply patches, build
tools/check-plugins.ps1      health report: installed / patched / built
tools/add-plugin.ps1         add a plugin to the manifest and install it
patches/                     Questify compatibility patch
Vencord/                     local Vencord checkout (gitignored)
```

## Troubleshooting

- **A plugin is missing from Discord** — run `.\tools\check-plugins.ps1`, then `.\tools\sync-plugins.ps1 -Build` and restart Discord. Make sure the plugin is enabled in Vencord settings.
- **FakeDeafen button is missing** — enable "Show the FakeDeafen button" in its settings and restart Discord. The `Ctrl+Shift+Q` keybind works independently.
- **Questify build errors after updating** — `sync-plugins.ps1 -Update` reapplies the patch; if the patch no longer applies, upstream changed and the patch needs updating.
- **SoundboardToVoice: others cannot hear the sound** — enable "Force WebRTC" in its settings, restart Discord, then leave and rejoin the voice channel. Run `node tools\check-patches.mjs` inside `Vencord\src\userplugins\soundboardToVoice` to see whether a Discord update broke a patch.
- **Voice sounds different or screen-share audio breaks** — SoundboardToVoice switches the desktop client from Discord's native voice engine to WebRTC. Disable "Force WebRTC" or the plugin and restart to return to the native engine.
- **Discord updated and Vencord stopped loading** — rebuild and reinject: `.\tools\sync-plugins.ps1 -Build`, then `cd Vencord; pnpm inject`.
- **`pnpm` is not recognized** — run `corepack enable` once, then retry.

## Planned

- **fullSearch** — search beyond Discord's result cap, a local IndexedDB index of messages you have seen, and an optional AI "deep-think" panel over results (OpenAI-compatible endpoint).

## Risks

- Questify's auto-completion can modify how Quest progress is reported. Discord has warned users about this; only enable the automation you are comfortable with.
- FakeDeafen and FakeNitro change what other users see (deafen state, Nitro perks). Use them at your own risk.
- SoundboardToVoice sends sounds as your microphone audio and switches the desktop voice engine. Others hear the sound as you; server rules about soundboards still apply. Its audio path avoids soundboard API calls and usage tracking, but no client mod can guarantee it will never be detected.
- Vencord is a third-party modification; a Discord update can break plugins until the bundle is rebuilt.
- This project is not affiliated with Discord, Vencord, or the plugin authors.

## Credits and license

- [Vencord](https://github.com/Vendicated/Vencord) — GPL-3.0.
- [Questify](https://github.com/EtorixDev/questify) by EtorixDev — GPL-3.0-or-later. The compatibility patch is a derivative and is distributed under the same license.
- [SoundboardToVoice](https://github.com/achrafguemati/SoundboardToVoice) — GPL-3.0-or-later.
- [FakeDeafen](https://github.com/achrafguemati/vencord-fakedeafen).

This repository is licensed under GPL-3.0; see [LICENSE](LICENSE).
