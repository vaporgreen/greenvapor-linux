<div align="center">

<img src="docs/logo.png" alt="GreenVapor Linux" width="230" />

# GreenVapor Linux Manager (`gvlinux`)

**Zero-root manager and installer (CLI + WebUI + in-Steam overlay + Decky QAM) for SteamOS, Steam Deck, Legion Go, Bazzite, CachyOS and other Linux desktops.**

**English** | [Português (Brasil)](README.pt-BR.md) | [Screenshots](#screenshots) | [Install](#quick-install) | [How it works](#how-it-works) | [Commands](#key-commands) | [License](#license) | [Releases](https://github.com/vaporgreen/greenvapor-linux/releases/latest)

<br />

[![Latest Release](https://img.shields.io/github/v/release/vaporgreen/greenvapor-linux?style=flat-square&color=4caf50&label=release)](https://github.com/vaporgreen/greenvapor-linux/releases/latest)
[![Total Downloads](https://img.shields.io/github/downloads/vaporgreen/greenvapor-linux/total?style=flat-square&color=2e7d32&label=downloads)](https://github.com/vaporgreen/greenvapor-linux/releases)
[![License](https://img.shields.io/badge/license-All%20Rights%20Reserved%20%28personal%20use%29-c62828?style=flat-square)](LICENSE)
![Platform](https://img.shields.io/badge/platform-SteamOS%20%7C%20Linux%20x86__64-1a2416?style=flat-square)

</div>

---

## Screenshots

| Visual WebUI — Dashboard & Doctor (`gvlinux gui`) | GreenTools engine status |
| :---: | :---: |
| ![GreenVapor Linux Manager WebUI](docs/webui.png) | ![GreenTools engine](docs/webui-engine.png) |

| Steam Store — Add via GreenVapor | SteamOS Gaming Mode — Decky Loader QAM (`...`) |
| :---: | :---: |
| ![Add via GreenVapor on Steam Store](docs/store-add.png) | <img src="docs/decky-qam.png" alt="GreenVapor Decky QAM Plugin" width="260" /> |

<div align="center">
  <img src="docs/desktop-manager.png" alt="GreenVapor Manager inside Steam (Desktop Mode)" width="760" />
  <br/><sub>GreenVapor Manager running inside the Steam client — Desktop Mode</sub>
</div>

---

## Quick Install

```sh
curl -fsSL https://raw.githubusercontent.com/vaporgreen/greenvapor-linux/main/install.sh | sh
```

Coming from another tool (stm, luatools-moon / Lumen, headcrab)? Preview and archive its leftovers first — reversible, never touches games, saves or `stplug-in/*.lua`:

```sh
gvlinux cleanup          # preview
gvlinux cleanup --yes    # archive
```

### Offline / local install (files from a release)

```sh
sh install.sh ./gvlinux-linux-amd64 ./greenvapor-linux-bundle-x64.tar.gz ./greenvapor-base-stack.tar.gz
```

### Uninstall (keeps games, saves and Lua scripts)

```sh
curl -fsSL https://raw.githubusercontent.com/vaporgreen/greenvapor-linux/main/uninstall.sh | sh
```

Also available as `gvlinux purge --yes` or the **Uninstall / Purge** button in `gvlinux gui`.

### Decky Loader plugin (Gaming Mode `...` menu)

Download **`GreenVapor.zip`** from the [latest release](https://github.com/vaporgreen/greenvapor-linux/releases/latest) and install it via **Decky Loader → Developer → Install Plugin from ZIP**. After that it updates together with `gvlinux`.

### Updates

`gvlinux` checks for a new release by itself when Steam starts (at most every 6 hours) and verifies every download against `SHA256SUMS.txt`. You can also run `gvlinux update`, or press **Update** in the Decky plugin.

---

## How it works

| Piece | What it is |
| --- | --- |
| **GreenTools engine** (`GreenTools.so`) | Our own clean-room engine, loaded into the 64-bit Steam client (`steamrt64`). Handles ownership of the games you add, DLC, depot keys, downloads, achievements in the library, Family Sharing and profile presence. It resolves what it needs from each new Steam build by itself, and checks itself on every Steam update (`gvlinux engine selfcheck`). |
| **Native sidecar** | Adds the GreenVapor button and overlay inside Steam (Desktop and Gaming Mode): add/remove games from the Store page, library, engine options, cloud, sources, diagnostics. Replaces Lumen/LuaTools, which are no longer used. |
| **GreenVapor API** (`api.greenvapor.xyz`) | Our own server for game scripts, depot manifests and game fixes (no third-party login needed). Other sources (GreenHill, Hubcap, custom) can be added with `gvlinux sources`. |
| **Manifest donation** | On by default: when you own a game whose manifest the community is missing, your client sends Steam's short request code for it so the server can fetch it. Only games you own; turn it off with `DonateManifestCodes: no` in the engine options. |
| **CloudRedirect (64-bit port)** | Cloud saves for games you added, stored on OneDrive, Google Drive (with your own OAuth client) or a local folder. |
| **SLSsteam (32-bit only)** | Shipped only in the 32-bit bundle, for legacy Steam clients. The 64-bit bundle runs on the engine alone: up to v1.10.3 it also carried SLSsteam as a fallback, removed from v1.11.0. Its source and our changes are published under AGPL v3 (see [License](#license)). |

`install.sh` picks the 64-bit bundle on `steamrt64` clients (SteamOS, Steam Deck, Legion Go, Bazzite, current Linux) and the 32-bit bundle on legacy `ubuntu12_32` clients.

---

## What `gvlinux` does

- **Diagnostics and auto-repair** (`doctor` / `fix`): checks the launcher, engine, injection, CEF port (Decky Loader coexistence on `8080`), Gaming Mode hook, CloudRedirect, achievement schemas, leftovers from other tools, and repairs what it safely can.
- **Games**: search the Steam Store and delisted games, add/remove by AppID, game fixes from our server, SteamStub detection and one-click `--steamless`, Proton helper for proxy DLLs (`WINEDLLOVERRIDES`) and alternate executables — always preserving your existing launch options.
- **Achievements**: local schemas (`gvlinux cheevo`) and the full achievement list in the Steam library for added games.
- **Saves and safety**: Proton save backup/restore, snapshots and rollback, `steam --vanilla`, privacy-scrubbed support bundle.
- **Languages**: English, Português (Brasil), Español; the in-Steam overlay also has Русский and 中文.

---

## Key Commands

```sh
gvlinux gui                               # Visual WebUI in your browser
gvlinux doctor                            # Full diagnostics
gvlinux fix                               # Safe auto-repair
gvlinux cleanup [--yes]                   # Archive leftovers from other Steam tools (reversible)
gvlinux catalog search "Deadpool"         # Search Store + delisted games by name or AppID
gvlinux catalog add 224060                # Add a game by AppID
gvlinux catalog remove 224060             # Remove it
gvlinux sources list                      # Manifest sources (GreenVapor API, GreenHill, Hubcap, custom)
gvlinux engine status                     # GreenTools engine state
gvlinux engine selfcheck                  # Check the engine against your current Steam build
gvlinux cheevo                            # Generate missing achievement schemas
gvlinux cloud                             # CloudRedirect status and recent log
gvlinux cloud login gdrive|onedrive       # Sign in to a cloud provider
gvlinux cloud gdrive-client import        # Use your own Google OAuth client (recommended)
gvlinux saves backup <appid>              # Back up Proton prefix + userdata + cloud saves
gvlinux saves restore <backup-id>         # Restore a save backup
gvlinux games                             # Installed games + SteamStub scan
gvlinux steamless enable <appid>          # Add --steamless, keeping launch options
gvlinux proton scan [appid]               # Detect proxy DLLs / alternate .exe files
gvlinux proton autofix <appid>            # Apply the missing WINEDLLOVERRIDES
gvlinux presence on|off                   # Show added games on your profile as non-Steam shortcuts
gvlinux snapshot create "before-upd"      # Safety snapshot
gvlinux rollback <snapshot-id>            # Restore a snapshot
gvlinux support-bundle                    # Diagnostic .zip for support (personal data removed)
gvlinux update                            # Check and install the latest release
gvlinux vanilla                           # Launch Steam without any hooks
gvlinux purge --yes                       # Restore stock Steam (keeps games & stplug-in)
```

---

## License

**GreenVapor's own software — All Rights Reserved (personal use).** See [LICENSE](LICENSE) and [NOTICE](NOTICE).

- You are free to download and use `gvlinux` for personal, non-commercial use. Its source code is not published; this repository holds the install/uninstall scripts, documentation and the AGPL material below.
- Copying, porting, modifying or redistributing GreenVapor's own software needs written permission from `vaporgreen`.

**Third-party components keep their own licenses** (details in [NOTICE](NOTICE)):

- **SLSsteam / slsteam-moon** (32-bit bundle; 64-bit bundles up to v1.10.3) — GNU AGPL v3. Our changes are in [`patches/`](patches/), and the complete source of the exact binaries we ship is attached to every release (from v1.10.3) as `slsteam-greenvapor-source.tar.gz`.
- **CloudRedirect** — MIT ([LICENSE-MIT-CloudRedirect](LICENSE-MIT-CloudRedirect)).
- **Steamless** — atom0s.

## Credits

GreenVapor builds on and thanks the work of:

- **SLSsteam** — AceSLS; **slsteam-moon** — Rafie-kun, Swwapys
- **CloudRedirect** — Selectively11 / crghofficial, madoiscool, swwayps
- **Steamless** — atom0s
- **LuaTools / Lumen** — the community projects that came before the native sidecar
