# Cossacks: The Art of War on a Raspberry Pi 4

Runs your GOG copy of **Cossacks: The Art of War** on a Raspberry Pi 4 through Hangover 11.16
with its WowBox64 x86 back-end and `cnc-ddraw`, borderless full screen. **You need your own copy
of the game** (the GOG offline installer); nothing from the game is in this repository and the
game's executable is not modified.

**Status: preliminary (0.1.0).** The play setup is measured; this folder's `setup.sh` has not yet
been run on a Pi. See [CHANGELOG.md](CHANGELOG.md).

Measured on a Pi 4 (4 GB), counting real game frames: **24 FPS** in the credits battle (hundreds
of units) and **22-27 FPS** in a live skirmish, at a 1280x800 display mode that the monitor
scales to the whole screen. The cost on a Pi 4 grows with the size of the picture, not with the
game's resolution or the battle: the same battle at a native 2240x1400 runs 11 FPS. Save and load
work. Sound is off (it crackled).

## Setup

On the Pi (64-bit Raspberry Pi OS / Debian 13 "trixie", labwc desktop), from a copy of this
folder, with your GOG installer `setup_cossacks_art_of_war_2.1.0.13.exe` (237,844,672 B, SHA-256
`1bc04d8bb95cecaf3f224fa9e627edf9b357bee49056ae502bdb0924fff36427`) in a folder such as
`~/cossacks-installer`:

```sh
scripts/pi/setup.sh --installer ~/cossacks-installer --check   # checks only, changes nothing
scripts/pi/setup.sh --installer ~/cossacks-installer
```

It installs `innoextract`, `wlr-randr`, `imagemagick`, `curl`, `python3` and `ca-certificates`
if missing, and Hangover 11.16 with WowBox64 (`hangover-wine`, `hangover-wowbox64`) from the
official release if absent. apt is simulated first and stops if any installed package would be
upgraded or removed, unless you add `--allow-upgrades`. It unpacks the game into `~/caow`
(`--home DIR` for another place), creates the Wine prefix, installs `cnc-ddraw` 7.1.0.0 and a
**Cossacks: The Art of War** shortcut (`~/.local/share/applications` and `~/Desktop`;
`--no-desktop` skips it). Exit code 3 (`NEEDS YOU: ...`) means it stopped on something only you
can fix.

## Playing

Start it from the shortcut or with `~/caow/scripts/pi/play.sh`. The screen switches to 1280x800
(1280 wide in your screen's shape) and back when the game ends. Expect about a minute of black
screen before the main menu. In a match, **F12** opens the game menu (save, load, quit).

| Option | Meaning |
|---|---|
| `--res auto` | Default: 1280 wide in the screen's shape. Best on a Pi 4. |
| `--res WxH` | Another display mode, e.g. `1440x900` (~20 FPS on a Pi 4), `1680x1050`, `1920x1080` (for a Pi 5). If the screen does not offer it, the display is left alone and cnc-ddraw scales the game. |
| `--res native` | Leave the display mode alone (slowest on a Pi 4). |
| `--fps` | Mesa's counter. It shows ~60 because cnc-ddraw re-presents frames; it is not the game's frame rate. |

The resolution chosen here replaces the one in the game's Options menu on each start.

## Files

| File | Purpose |
|---|---|
| `scripts/pi/setup.sh` | Whole setup (`setup_interface` 1) |
| `scripts/pi/play.sh` | Starts the game; used by the shortcut |
| `scripts/pi/uninstall.sh` | Removes the game home (game, saves, Wine prefix) and shortcuts; asks first; apt packages stay |
| `scripts/pi/install-cnc-ddraw.sh` | Downloads `cnc-ddraw` 7.1.0.0 (SHA-256 checked) and installs it as `mdraw.dll`; `--remove` restores GSC's |
| `config/pi4-caow.env` | Game settings (`GAME_DIR`, `GAME_EXE`) |
| `config/track-hangover.env` | Hangover paths and the game's Wine prefix |
| `config/profile-play.env` | WowBox64 with `BOX64_DYNAREC_CALLRET=1` |
| `config/cnc-ddraw/ddraw.ini` | cnc-ddraw settings for `dmcr.exe` (borderless full screen, all CPUs, bilinear) |
| `config/desktop/Cossacks-Art-of-War.desktop` | Shortcut template (`@GAME_HOME@` filled by `setup.sh`) |
| `THIRD-PARTY-NOTICES.md` | Licenses, downloads and changes to the game folder |

## License

The scripts, configuration and docs here are MIT ([LICENSE](../../LICENSE)). Hangover/Wine
(LGPL 2.1+), Box64/WowBox64 (MIT) and `cnc-ddraw` (MIT) keep their own licenses and are
downloaded during setup. **Cossacks: The Art of War** is a commercial game and is not included.
See [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).
