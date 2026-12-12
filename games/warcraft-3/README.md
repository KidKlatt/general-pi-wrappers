# Warcraft III: Reign of Chaos on a Raspberry Pi 5 or 4

Runs your own retail copy of **Warcraft III: Reign of Chaos** on a Raspberry Pi through a private
copy of Hangover 11.16 with its FEX x86 back-end, always full screen. The game is not sold on GOG:
**you supply an image of your own disc, its CD key and Blizzard's 1.27b patch.** Nothing from the
game is in this repository and its files are changed only by Blizzard's own patch.

**Status: preliminary (0.1.1).** See [CHANGELOG.md](CHANGELOG.md) for what was tested.

| Frames per second | Pi 5 (8 GB), 1920x1080 screen | Pi 4 (4 GB), 2240x1400 screen |
|---|---|---|
| Night Elf campaign, last battle (Mount Hyjal) | 56-58, lowest 48 | 27, lowest 16 |

Both with the game at 800x600, scaled to the whole screen. The Pi 4 runs at low detail, which the
setup chooses there. Movies play at 24 frames per second with sound.

## Setup

You need 64-bit Raspberry Pi OS / Debian 13 "trixie" with its normal desktop on a screen, about
8 GB free, and these two files in one folder, for example `~/wc3-files`:

| File | Tested with |
|---|---|
| An image (`.iso`) of your Reign of Chaos CD, volume label `WARCRAFT_III` | 662,675,456 B, SHA-256 `c2165fd3ff22e76127c13baff845570b52f6481def519784335b844a9e240057` |
| Blizzard's patch `War3ROC_127b_English.exe` | 31,083,760 B, SHA-256 `a431888d27317560c9c8a96821b74e9fc2d6a696c4108fa0c9fcce5b99636c9c` |

Other images of the disc give a note and continue. A Pi 5 also needs the 4 KB-page kernel: add the
line `kernel=kernel8.img` to `/boot/firmware/config.txt` and reboot (the script tells you if it is
missing).

On the Pi, from a copy of this folder:

```sh
scripts/pi/setup.sh --installer ~/wc3-files --check   # checks only, changes nothing
scripts/pi/setup.sh --installer ~/wc3-files
```

**In the middle, Blizzard's installer opens on the Pi's screen and waits for you**: click *Install
Warcraft III*, accept the license, type your name and CD key, keep the suggested folder. The script
notices when it is finished and does the rest. [docs/SETUP.md](docs/SETUP.md) goes through it step
by step, with what to do when something stops.

Everything goes into `~/wc3` (`--home DIR` for another place): Hangover, the game, its own Wine
prefix, LAV Filters for the movies, and the unpacked disc. A Wine you already have is left alone.
A **Warcraft III: Reign of Chaos** shortcut is added to the desktop and the menu (`--no-desktop`
skips it).

From apt it installs only what is missing of `7zip`, `curl`, `ca-certificates`, `python3`, `procps`,
`imagemagick`, `gcc`, `libc6-dev`, `libx11-dev` and the libraries Hangover needs. apt is simulated
first, and setup stops if an installed package would be upgraded or removed, unless you add
`--allow-upgrades`. Exit code 3 (`NEEDS YOU: ...`) means it stopped on something only you can do.
Running it again from a newer copy of this folder updates the scripts and keeps the game and saves.

## Playing

Start it from the shortcut or with `~/wc3/scripts/pi/play.sh`; `--fps` shows a frame-rate counter.

- **Escape** skips a movie. **F10** opens the menu in a match (save, load, quit).
- Resolution and detail are in the game's *Options > Video*. After changing to a widescreen
  resolution, quit and start the game again: until then black bars cover the edges of the picture.
- Saves are in `~/wc3/game/save`.

To remove the game with its saves: `~/wc3/scripts/pi/uninstall.sh` (asks first). Do not pass `~/wc3`
on to anyone: it holds your copy of the game, registered with your CD key.

## Known limits

- On one day of testing, campaign movies closed the game on a Pi 5 (`BadRROutput` in the log). It
  did not happen again later, and the cause was not found.
- The Frozen Throne, Battle.net and multiplayer have not been tried.

## Files

| File | Purpose |
|---|---|
| `scripts/pi/setup.sh` | Whole setup (`setup_interface` 1) |
| `scripts/pi/play.sh` | Starts the game; used by the shortcut |
| `scripts/pi/uninstall.sh` | Removes the game home (game, saves, Wine prefix) and shortcuts; asks first; apt packages stay |
| `tools/sidebars.c` | Paints the unused screen edges beside the 4:3 picture black; built on the Pi |
| `config/pi-wc3.env` | Game settings (`GAME_DIR`, `GAME_EXE`) |
| `config/track-hangover.env` | Hangover paths and the game's Wine prefix |
| `config/profile-play.env` | OpenGL, FEX settings, Wine's winegstreamer off |
| `config/desktop/Warcraft-III.desktop` | Shortcut template (`@GAME_HOME@` filled by `setup.sh`) |
| `docs/SETUP.md` | Setup guide and troubleshooting |
| `THIRD-PARTY-NOTICES.md` | Licenses, downloads and changes to the game folder |

## License

The scripts, configuration, `tools/sidebars.c` and docs here are MIT ([LICENSE](../../LICENSE)).
Hangover/Wine, FEX and LAV Filters keep their own licenses and are downloaded during setup.
**Warcraft III: Reign of Chaos** is a commercial game and is not included. See
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).
