# Ravenwatch

A World of Warcraft: Forever addon for friends who play at different times. Every time you log in, you see what your friends did while you were away: how many levels they gained, which bosses they defeated, where they died, what they found, and where they are now.

The name comes from Odin's two ravens. Every day they fly over the world and tell Odin what happened:

| Part | What it does |
| --- | --- |
| **Ravenwatch** | The in-game addon. It records what happens to you and shows what happened to your friends. |
| **Huginn** | A small app that runs in the background on your computer. When you log out, it carries your chronicle to a shared folder, and it brings your friends' chronicles into your game. |
| **Ravenwatch_Muninn** | A small data addon that Huginn writes for you. It holds your friends' news; you never touch it. |

```
You log out        ─▶ Huginn puts your chronicle in the shared folder ─▶ Google Drive / Dropbox syncs it
Your friend logs in ◀─ the game loads Ravenwatch_Muninn ◀─ their Huginn has already written it
```

The addon never goes online. Huginn never touches the game: it only reads the addon's saved file and writes a data file back. That file holds data only, never code, so a friend's file can't run anything in your game.

## Setup (for each friend)

### 1. Shared folder (one person, once)

Create a folder called `Ravenwatch` in Google Drive (or Dropbox, or OneDrive) and share it with your friends with edit rights. Everyone needs the desktop app of that service, so the folder shows up as a normal folder on their computer.

### 2. The addon

1. Download the latest `Ravenwatch-vX.Y.Z-forever.zip` from this repository's **Releases** page.
2. Copy the `Ravenwatch` folder from the zip into:
   - Windows: `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\`
   - macOS: `/Applications/World of Warcraft/_forever_/Interface/AddOns/`

Once Ravenwatch is on CurseForge, you can install it with the CurseForge app instead.

### 3. Huginn

1. From the same Releases page, download the Huginn build for your system:
   - Windows: `Huginn-…-windows-amd64.zip`
   - macOS on Apple silicon (M1 and later): `Huginn-…-darwin-arm64.zip`
   - macOS on Intel: `Huginn-…-darwin-amd64.zip`
   - Linux: `Huginn-…-linux-amd64.zip`
2. Unzip it and run Huginn. The first time, it asks three questions:
   - **Your name:** the name your friends will see, for example `Kaan`. Each friend needs a different name.
   - **WoW Forever folder:** the folder that holds `Interface` and `WTF`. Huginn usually finds it on its own; just press Enter.
   - **Shared folder:** where the folder from step 1 is on your computer.
3. Minimize the window and leave it running. To change the answers later, run `huginn -setup`.

**macOS, first launch:** Huginn is not signed, so macOS may block it. Run this once in Terminal:

```bash
xattr -d com.apple.quarantine ~/Downloads/huginn
```

**Windows, first launch:** if you see "Windows protected your PC", choose *More info → Run anyway*.

**Start with your computer:** on Windows, put a shortcut to `huginn.exe` in the folder that `Win+R → shell:startup` opens. On macOS, add it under *System Settings → General → Login Items*.

> Run Huginn once **before** you start WoW. The game only reads the addon list when it starts, so if the `Ravenwatch_Muninn` folder appears while the game is open, restart the game once.

## In game

| Command | What it does |
| --- | --- |
| `/ravenwatch` or `/rwatch` | Opens or closes the window. Where the game has it, it is also in the minimap addon menu. |
| `/ravenwatch away` | Shows the "While you were away" summary again. |
| `/ravenwatch lang de` | Changes the language. There is also a language menu at the top right of the window. |

Languages: English, Deutsch, Français, Español, Português, Italiano, Русский, 한국어, 简体中文, 繁體中文, Türkçe. Ravenwatch starts in your game's language. Turkish has no WoW client, so pick it once by hand.

Your friends' latest news shows up when you log in or after `/reload`.

## Development

```bash
cd huginn && go test ./...   # Huginn tests
lua tests/smoke.lua          # the addon, against a fake WoW API
./tests/e2e.sh               # two players, the real Huginn, the real addon
```

To release, update `CHANGELOG.md`, then push a tag:

```bash
git tag v0.1.0 && git push origin v0.1.0
```

GitHub Actions puts the addon zip and four Huginn builds on the Releases page. If `CF_API_KEY` is set, it also uploads the addon to CurseForge. Tags containing `alpha` or `beta` become pre-releases.

### Connecting CurseForge (once)

1. Create a new WoW project on CurseForge called Ravenwatch. Use `CURSEFORGE.md` for the description.
2. Add the project ID to `Ravenwatch.toc`: `## X-Curse-Project-ID: 123456`
3. Create an API token at https://legacy.curseforge.com/account/api-tokens and add it on GitHub under *Settings → Secrets and variables → Actions* as `CF_API_KEY`.

## Not yet checked in game

This version has not been run inside the game yet. On the first evening, check:

- **Interface number:** `## Interface: 16001` in `Ravenwatch.toc`. The CurseForge packager recognizes it as WoW Forever. To confirm, type `/dump select(4, GetBuildInfo())` in game. If it doesn't match, ticking "Load out of date AddOns" in the addon list also works.
- **AddOns folder:** if the game folder is not called `_forever_`, fix the paths above.
- **Fonts:** the game font may lack some letters (for example Turkish `ş, ğ, ı`), which then show as boxes. Please open an issue.
- **Boss kills:** they come from the `ENCOUNTER_END` event. It is not known yet whether Forever hides its values from addons.

## License

MIT
