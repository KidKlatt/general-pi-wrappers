# Setting up Rise of Nations: Gold Edition on a Raspberry Pi

One script, [`scripts/pi/setup.sh`](../scripts/pi/setup.sh), sets up:

- a **private copy of Hangover 11.16** (Wine for ARM with the FEX emulator for 32-bit x86
  programs) in `~/ron/hangover`. Your system's Wine, if any, is not touched;
- **five Wine files rebuilt** from Hangover's own source with this project's patch
  ([`patches/wine-hangover-11.16-ron.patch`](../patches/wine-hangover-11.16-ron.patch)). Every
  change is switched on by a variable in `config/profile-play.env`, which says what each one is for;
- the game, unpacked from your two disc images, with your two patched executables;
- a Wine prefix with Microsoft's core fonts, the disc's fonts and MSXML 4, and the tested settings;
- shortcuts and `scripts/pi/play.sh`.

It takes about 7 minutes on a Pi 5. It has not been timed on a Pi 4.

## What you need

| | |
|---|---|
| Pi | Raspberry Pi 5 (8 GB, played) or Pi 4 (4 GB, base game only tested). A Pi 5 needs the 4 KB-page kernel; the script says how. |
| OS | 64-bit Raspberry Pi OS (or Debian) **13 "trixie"** with its normal Wayland desktop (labwc), logged in on a monitor. |
| Disk | 10 GB free in your home folder. |
| Network | Internet on the Pi, for Hangover, llvm-mingw, Hangover's Wine source and Microsoft's core fonts. |
| **Game files** | **Required, all four, from you:** images of your own two discs (`CD [RONGOLD1].iso`, `CD [RONGOLD2].iso`) **and** a patched `nations.exe` and `patriots.exe`. The setup does not supply or download any of them. |
| Product keys | From your own copy. You type them into the game's own dialogs. |
| Account | A normal user with sudo (for apt). |

The setup recognises the discs by their volume label, so the image files can have other names.
General Pi Manager looks for the names above.

## Steps

1. Copy the four files into one folder on the Pi, for example `~/ron-files`.
2. Get this folder onto the Pi (a clone of general-pi-wrappers, or general-pi-manager does it).
3. Check first (changes nothing):

   ```bash
   <this folder>/scripts/pi/setup.sh --check --installer ~/ron-files
   ```

4. Run it inside tmux, so a dropped SSH session does not stop the build:

   ```bash
   tmux new -s setup
   <this folder>/scripts/pi/setup.sh --installer ~/ron-files
   ```

   If it stops, fix what it says and run the same command again: finished steps are skipped
   (markers in `~/ron/.setup/`).

5. Start **Rise of Nations** or **Rise of Nations: Thrones and Patriots** from the desktop or app
   menu. The first start asks for that game's product key, then shows the licence.

A black screen early on is a movie that cannot play: press Escape. Press Return at the title screen.
The main menu takes about 75 seconds on a Pi 5 and about 6 minutes on a Pi 4.

## Options

| `play.sh` | |
|---|---|
| (none) | Rise of Nations |
| `--expansion` | Thrones and Patriots |
| `--fps` | Mesa's frame-rate counter in the top-left corner |

| `setup.sh` | |
|---|---|
| `--installer DIR` | Folder with your four files. |
| `--home DIR` | Game home (default `~/ron`). |
| `--jobs N` | Parallel build jobs (default 3). |
| `--allow-upgrades` | Continue if apt would upgrade or remove packages (default: stop and show them). |
| `--no-desktop` | No shortcuts. |
| `--check` | Only check. |

The game starts at 1280x768, scaled to your display; change it in the game's options. If the saved
resolution is not available on the display in use (the game would close at once), `play.sh` goes
back to 1280x768.

Saves are in `~/ron/prefixes/hangover/drive_c/users/<you>/Documents/My Games/Rise of Nations/`.

## Known issues

- Very large battles slow down late in the game: about 20 FPS on a Pi 5 with eight nations at war.
- Intro movies are skipped.
- Thrones and Patriots and large battles have not been tried on a Pi 4.
- One custom World War 2 scenario stops with "INDEXBUFFER BAD THING". The cause is not found.
- Multiplayer has not been tried.

## apt packages the setup installs (only those missing)

`7zip tmux curl ca-certificates xz-utils patch git winetricks cabextract python3 wlr-randr gcc
libc6-dev make flex bison pkg-config binutils libx11-dev libegl-dev libgl-dev libwayland-dev
libxkbcommon-dev libxkbregistry-dev`, plus the runtime libraries Hangover's Wine package depends
on. The uninstaller leaves them.

## Removing it

`~/ron/scripts/pi/uninstall.sh` removes `~/ron` (the game, **your saves**, the Wine prefix and
everything the setup built) and the shortcuts, after asking (`--check` only lists).
