# Empire Earth Gold Edition on a Raspberry Pi

**Beta (0.9.0).** Play **Empire Earth Gold Edition** (the GOG release,
2001, 32-bit x86, DirectDraw/Direct3D) on a Raspberry Pi 4 through Hangover 11.16 (Wine for ARM
with the FEX x86 emulator). **You need your own copy of the game**; this folder holds only the
setup scripts, configuration and a patch for Wine. The game files are not modified.

It is playable on a Pi 4, full screen (800x600, scaled to the display). In 46 minutes of real
play the game ran at 25 FPS on average (5 % of the time below 17, 5 % above 35). Benchmarks: a
small skirmish at its start 33-47 FPS, the start of a large scenario 19-26. **Large battles are
still slow, about 9 FPS**, and there is a rare freeze when selecting units, with a switch that
avoids it. See [known issues](docs/NEW-PI-SETUP.md#known-issues) before you play. A Pi 5 should
be faster, but nobody has tried it.

## Quick start

You need a Raspberry Pi 4 with 64-bit Raspberry Pi OS / Debian 13 "trixie" and its Wayland
desktop, about 10 GB free, internet, and your GOG **offline backup installer**
`setup_empire_earth_gold_2.0.0.2974_gog_v3_(78415).exe` in `~/gog`. Then, on the Pi:

```bash
tmux new -s setup
<this folder>/scripts/pi/setup.sh --installer ~/gog
```

About 15 minutes later (most of it building five Wine files from source), start the game
from the **Empire Earth** shortcut. Full guide: [docs/NEW-PI-SETUP.md](docs/NEW-PI-SETUP.md).

`~/eeg/scripts/pi/uninstall.sh` removes `~/eeg` (game, saves, Wine prefix, the build) and the
shortcuts after asking (`--check` only lists); apt packages stay.

## License

This project's own scripts, configuration and docs are under the [MIT license](../../LICENSE).
The Wine patch is under Wine's license (LGPL 2.1 or later), and the setup downloads and builds
other projects (Hangover, Wine, FEX, llvm-mingw, Microsoft's DirectMusic through winetricks) with
their own licenses. The game is commercial and not included. **Check the licenses before you reuse
or redistribute anything;** see [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

## How it was made

Worked out by coding agents, with a person play-testing, in about 100 measured experiments in the General_Pi_Workshop
(`projects/empire-earth-gold/`): traces and profiles first, then one Wine change at a time, each
behind an environment variable.
