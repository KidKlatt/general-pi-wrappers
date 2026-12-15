# Star Wars: Battlefront II (Classic, 2005) on a Raspberry Pi

**Early beta (0.5.0).** Play **STAR WARS Battlefront II (Classic, 2005)** (the GOG release, 32-bit
x86, Direct3D 9) full screen on a Raspberry Pi 5 through Hangover 11.16 (Wine for ARM with the FEX
x86 emulator). **You need your own copy of the game**; this folder holds only the setup scripts,
configuration, a small patch for Wine and the source of a small helper DLL. The game's own files are
not modified.

| Pi 5, 1280x800, graphics on Low | spawn | standing | moving |
|---|---|---|---|
| Endor (heaviest map) | 67 | 49 | 49 FPS |
| Geonosis | 80 | 73 | 79 FPS |
| Hoth | 72 | 66 | 73 FPS |
| Mustafar | 54 | 74 | 80 FPS |

The game caps itself at 80 FPS. A 10-minute Endor battle never went below 41 FPS. A battle loads in
about 5 seconds. Tested: Instant Action, Galactic Conquest (with saving and loading), a space battle
(80 FPS) and Hero Assault (59-69 FPS). Not tested: the story campaign, multiplayer. **Pi 5 only:** on a Pi 4 the game is borderline, so it
is not supported there. See
[known issues](docs/NEW-PI-SETUP.md#known-issues) before you play.

## Quick start

You need 64-bit Raspberry Pi OS / Debian 13 "trixie" with its Wayland desktop, 16 GB free, internet,
and all three files of your GOG **offline backup installer**
(`setup_star_wars_battlefront_ii_1.1_(10935).exe`, `...-1.bin` and `...-2.bin`) in `~/gog`. Then, on
the Pi:

```bash
tmux new -s setup
<this folder>/scripts/pi/setup.sh --installer ~/gog
```

When it is done, start the game from the **Star Wars: Battlefront II** shortcut, create a player
profile, and set the graphics to **Low** in Options > Video (a new profile starts on High, which is
too slow). Full guide: [docs/NEW-PI-SETUP.md](docs/NEW-PI-SETUP.md).

`~/swbf2/scripts/pi/uninstall.sh` removes `~/swbf2` (game, saves, Wine prefix, the build) and the
shortcut after asking (`--check` only lists); apt packages stay.

## License

This project's own scripts, configuration, docs and `tools/d3d9nosync` are under the
[MIT license](../../LICENSE). The Wine patch is under Wine's license (LGPL 2.1 or later), and the
setup downloads and builds other projects (Hangover, Wine, FEX, llvm-mingw) with their own licenses.
The game is commercial and not included. **Check the licenses before you reuse or redistribute
anything;** see [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

## How it was made

Worked out by coding agents in 13 measured experiments in the General_Pi_Workshop
(`projects/star-wars-battlefront-2/`), starting from the Star Wars: Battlefront wrapper.
