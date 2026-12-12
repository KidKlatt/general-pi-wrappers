# Cossacks: The Art of War on a Raspberry Pi 5 or 4

Runs your GOG copy of **Cossacks: The Art of War** on a Raspberry Pi through Hangover 11.16 with
its WowBox64 x86 back-end and `cnc-ddraw`, always full screen. **You need your own copy of the
game** (the GOG offline installer); nothing from the game is in this repository and the game's
executable is not modified.

**Status: beta (0.10.0).** See [CHANGELOG.md](CHANGELOG.md) for what was tested.

| Real game frames per second | Pi 5 (8 GB), 1920x1080 | Pi 4 (4 GB), 1280x800 |
|---|---|---|
| Credits battle, hundreds of units | 28-29 | 23-24 |
| Skirmish | 30 | 22-27 |

Sound and music are on. On a Pi 5 they play without skips over HDMI and Bluetooth, at no measurable
cost in speed. Sound with these settings has not been tried on a Pi 4 yet; if it crackles or slows
the game there, start with `--no-sound`. If loud battles sound rough, keep the Pi's own volume below
about 75 % and turn up the speaker instead.

## Setup

You need 64-bit Raspberry Pi OS / Debian 13 "trixie" with its normal desktop, about 7 GB free, and
your GOG installer `setup_cossacks_art_of_war_2.1.0.13.exe` (237,844,672 B, SHA-256
`1bc04d8bb95cecaf3f224fa9e627edf9b357bee49056ae502bdb0924fff36427`) in a folder such as
`~/cossacks-installer`. A Pi 5 also needs the 4 KB-page kernel: add the line `kernel=kernel8.img`
to `/boot/firmware/config.txt` and reboot (the script tells you if it is missing).

On the Pi, from a copy of this folder:

```sh
scripts/pi/setup.sh --installer ~/cossacks-installer --check   # checks only, changes nothing
scripts/pi/setup.sh --installer ~/cossacks-installer
```

It takes about a minute on a Pi 5 and asks no questions. Everything goes into `~/caow`
(`--home DIR` for another place):

- Hangover 11.16 from its official release, unpacked inside the game home. A Wine you already have
  is left alone. (If Hangover 11.16 with WowBox64 is already the system Wine, that one is used.)
- The game, unpacked from your installer, its own Wine prefix, and `cnc-ddraw` 7.1.0.0.
- `mixfix`, a tiny DLL built from `tools/mixfix`: without it, opening Options mutes the music.
- A **Cossacks: The Art of War** shortcut on the desktop and in the menu (`--no-desktop` skips it).

From apt it installs only what is missing of `innoextract`, `wlr-randr`, `imagemagick`, `curl`,
`python3`, `ca-certificates`, `gcc-mingw-w64-i686` and the libraries Hangover needs. apt is simulated first, and setup
stops if an installed package would be upgraded or removed, unless you add `--allow-upgrades`.
Exit code 3 (`NEEDS YOU: ...`) means it stopped on something only you can fix. Running it again
from a newer copy of this folder updates the scripts and settings and keeps the game and saves.

## Playing

Start it from the shortcut or with `~/caow/scripts/pi/play.sh`. In a match, **F12** opens the game
menu (save, load, Exit to Main Menu). Left idle in the main menu, the game plays its credits
battle; **Escape** brings the menu back.

| Option | Meaning |
|---|---|
| `--res auto` | Default: the largest mode with your screen's shape, up to 1920 wide on a Pi 5 and 1280 wide on a Pi 4. If that is not the current mode, the screen switches while the game runs and back when it ends. |
| `--res WxH` | Another size, e.g. `1280x720`, `1440x900`, `1680x1050`. If the screen does not offer it, the screen mode is left alone and cnc-ddraw scales the picture. |
| `--res native` | Leave the screen mode alone. |
| `--no-sound` | Start without sound and music. |
| `--fps` | Mesa's counter. It shows ~60 because cnc-ddraw repeats frames; it is not the game's frame rate. |

The resolution chosen here replaces the one in the game's Options menu on each start.

To remove the game with its saves: `~/caow/scripts/pi/uninstall.sh` (asks first).

## Files

| File | Purpose |
|---|---|
| `scripts/pi/setup.sh` | Whole setup (`setup_interface` 1) |
| `scripts/pi/play.sh` | Starts the game; used by the shortcut |
| `scripts/pi/uninstall.sh` | Removes the game home (game, saves, Wine prefix) and shortcuts; asks first; apt packages stay |
| `scripts/pi/install-cnc-ddraw.sh` | Downloads `cnc-ddraw` 7.1.0.0 (SHA-256 checked) and installs it as `mdraw.dll`; `--remove` restores GSC's |
| `scripts/pi/install-mixfix.sh` | Builds `tools/mixfix` and installs it as `minmm.dll`; `--remove` restores GSC's |
| `tools/mixfix/` | Source of the music volume fix |
| `config/pi4-caow.env` | Game settings (`GAME_DIR`, `GAME_EXE`) |
| `config/track-hangover.env` | Hangover paths and the game's Wine prefix |
| `config/profile-play.env` | WowBox64 with `BOX64_DYNAREC_CALLRET=1`, 60 ms sound buffer |
| `config/cnc-ddraw/ddraw.ini` | cnc-ddraw settings for `dmcr.exe` (borderless full screen, all CPUs, bilinear) |
| `config/desktop/Cossacks-Art-of-War.desktop` | Shortcut template (`@GAME_HOME@` filled by `setup.sh`) |
| `THIRD-PARTY-NOTICES.md` | Licenses, downloads and changes to the game folder |

## License

The scripts, configuration and docs here are MIT ([LICENSE](../../LICENSE)). Hangover/Wine
(LGPL 2.1+), Box64/WowBox64 (MIT) and `cnc-ddraw` (MIT) keep their own licenses and are
downloaded during setup. **Cossacks: The Art of War** is a commercial game and is not included.
See [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).
