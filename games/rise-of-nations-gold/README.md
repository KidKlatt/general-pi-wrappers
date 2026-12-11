# Rise of Nations: Gold Edition on a Raspberry Pi

**Beta (0.9.0).** Play **Rise of Nations** and **Thrones and Patriots** (2003/2004, 32-bit x86,
Direct3D 8) on a Raspberry Pi through Hangover 11.16 (Wine for ARM with the FEX x86 emulator),
full screen. Played on a Pi 5, where an eight-nation battle on the largest map runs at about 43 FPS
on average and slows to about 20 late in the game. On a Pi 4 the base game runs at about 18-22 FPS
in a small game.

## You supply four files

The game is not sold on GOG. This folder holds only setup scripts, configuration and a patch for
Wine; **all four of these files are required, and you provide them yourself**:

| File | What it is |
|---|---|
| `CD [RONGOLD1].iso` | image of disc 1 of your own copy (volume label `RONGOLD1`) |
| `CD [RONGOLD2].iso` | image of disc 2 of your own copy (volume label `RONGOLD2`) |
| `nations.exe` | a patched executable of the base game |
| `patriots.exe` | a patched executable of Thrones and Patriots |

You also need the product keys of your copy: each game asks for its key the first time it starts.

## Quick start

You need 64-bit Raspberry Pi OS / Debian 13 "trixie" with its Wayland desktop, about 10 GB free
and internet. Put the four files in one folder, for example `~/ron-files`. Then, on the Pi:

```bash
tmux new -s setup
<this folder>/scripts/pi/setup.sh --installer ~/ron-files
```

Start the game from the **Rise of Nations** or **Rise of Nations: Thrones and Patriots** shortcut.
Full guide: [docs/NEW-PI-SETUP.md](docs/NEW-PI-SETUP.md).

`~/ron/scripts/pi/uninstall.sh` removes `~/ron` (game, saves, Wine prefix, the build) and the
shortcuts after asking (`--check` only lists); apt packages stay.

## License

This project's own scripts, configuration and docs are under the [MIT license](../../LICENSE).
The Wine patch is under Wine's license (LGPL 2.1 or later), and the setup downloads and builds
other projects with their own licenses. The game is commercial and not included. **Check the
licenses before you reuse or redistribute anything;** see
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

## How it was made

Worked out by coding agents, with a person play-testing, in about 50 measured experiments in the
General_Pi_Workshop (`projects/rise-of-nations-gold/`).
