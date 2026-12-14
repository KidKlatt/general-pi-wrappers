# Star Wars: Battlefront (Classic, 2004) on a Raspberry Pi

**Beta (0.9.0).** Play **STAR WARS Battlefront (Classic, 2004)** (the GOG release, 32-bit x86,
Direct3D 9) full screen on a Raspberry Pi 5 or Pi 4 through Hangover 11.16 (Wine for ARM with the
FEX x86 emulator). **You need your own copy of the game**; this folder holds only the setup scripts,
configuration, a small patch for Wine and the source of a small helper DLL. The game's own files are
not modified.

| 1280x800, the game's default graphics | Pi 5 | Pi 4 |
|---|---|---|
| Geonosis, 10-minute battle, average | 71 FPS | 31 FPS |
| Hoth, standing / moving | 80-84 / 78-81 FPS | 32 / 34 FPS |

A Pi 5 is recommended. On a Pi 4 heavy moments drop below 20 FPS. Instant Action and Galactic
Conquest (with saving and loading) were tested; multiplayer and the story campaigns were not. See
[known issues](docs/NEW-PI-SETUP.md#known-issues) before you play.

## Quick start

You need 64-bit Raspberry Pi OS / Debian 13 "trixie" with its Wayland desktop, 10 GB free, internet,
and both files of your GOG **offline backup installer**
(`setup_star_wars_battlefront_1.3.7.4_(40999).exe` and `...-1.bin`) in `~/gog`. Then, on the Pi:

```bash
tmux new -s setup
<this folder>/scripts/pi/setup.sh --installer ~/gog
```

About 5 minutes later on a Pi 5 (8 on a Pi 4), start the game from the **Star Wars: Battlefront**
shortcut. Full guide: [docs/NEW-PI-SETUP.md](docs/NEW-PI-SETUP.md).

`~/swbf/scripts/pi/uninstall.sh` removes `~/swbf` (game, saves, Wine prefix, the build) and the
shortcut after asking (`--check` only lists); apt packages stay.

## License

This project's own scripts, configuration, docs and `tools/d3d9nosync` are under the
[MIT license](../../LICENSE). The Wine patch is under Wine's license (LGPL 2.1 or later), and the
setup downloads and builds other projects (Hangover, Wine, FEX, llvm-mingw) with their own licenses.
The game is commercial and not included. **Check the licenses before you reuse or redistribute
anything;** see [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

## How it was made

Worked out by coding agents, with a person play-testing, in about 45 measured experiments in the
General_Pi_Workshop (`projects/star-wars-battlefront/`).
