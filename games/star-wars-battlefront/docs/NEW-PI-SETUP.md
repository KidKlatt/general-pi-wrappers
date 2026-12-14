# Setting up Star Wars: Battlefront (Classic, 2004) on a Raspberry Pi

One script, [`scripts/pi/setup.sh`](../scripts/pi/setup.sh), sets up:

- a **private copy of Hangover 11.16** (Wine for ARM with the FEX emulator for 32-bit x86
  programs) in `~/swbf/hangover`. Your system's Wine, if any, is not touched;
- **one Wine file rebuilt** from Hangover's own source with this project's small patch
  ([`patches/wine-hangover-11.16-swbf.patch`](../patches/wine-hangover-11.16-swbf.patch)): Direct3D
  fills its buffers without waiting for the render thread, and leaves and fences are cut out instead
  of drawn as solid squares;
- a small **Direct3D 9 wrapper** ([`tools/d3d9nosync`](../tools/d3d9nosync/d3d9nosync.c)), built on
  the Pi and put next to the game's executable. It stops the game from waiting for the graphics
  chip after every frame and saves the chip some needless full-screen passes;
- the game, unpacked from your GOG installer with `innoextract`;
- a Wine prefix with the registry values and serial step of GOG's installer;
- a desktop shortcut and `scripts/pi/play.sh`.

It takes about 5 minutes on a Pi 5 and 8 on a Pi 4 (both measured with an SSD), plus the apt
installs on a new Pi.

## What you need

| | |
|---|---|
| Pi | Raspberry Pi 5 (tested, 8 GB; recommended) or Raspberry Pi 4 (tested, 4 GB). A Pi 5 needs the 4 KB-page kernel (the script says how). |
| OS | 64-bit Raspberry Pi OS (or Debian) **13 "trixie"** with the normal desktop (labwc/Wayland). Hangover's package is built for trixie; the script refuses anything else. |
| Display | A monitor and the desktop logged in. |
| Disk | 10 GB free in your home folder (about 9 GB stay used; `build/`, `downloads/` and the compiler in `tools/llvm-mingw-*`, about 1.5 GB, can be deleted afterwards). |
| Network | Internet on the Pi. Downloads: Hangover's release and llvm-mingw (GitHub, SHA-256 pinned), Hangover's Wine source (`git clone` of tag `hangover-11.16`, commit checked). |
| Game | Your own **STAR WARS Battlefront (Classic, 2004)** from GOG as the **offline backup installer**, two files: `setup_star_wars_battlefront_1.3.7.4_(40999).exe` and `setup_star_wars_battlefront_1.3.7.4_(40999)-1.bin` (2.2 GB). |
| Account | A normal user with sudo (for apt). |

## Steps

1. Copy both installer files to the Pi, for example into `~/gog`.
2. Get this folder onto the Pi (a clone of general-pi-wrappers, or general-pi-manager does it).
3. Check first (changes nothing):

   ```bash
   <this folder>/scripts/pi/setup.sh --check --installer ~/gog
   ```

4. Run it inside tmux, so a dropped SSH session does not stop the build:

   ```bash
   tmux new -s setup
   <this folder>/scripts/pi/setup.sh --installer ~/gog
   ```

   If it stops, fix what it says and run the same command again: finished steps are skipped
   (markers in `~/swbf/.setup/`).

5. Start **Star Wars: Battlefront** from the desktop or app menu, or `~/swbf/scripts/pi/play.sh`.
   The first start asks you to create a player profile.

## Resolution and graphics

The game starts at **1280x800** (1280x720 on a display without that mode, such as most TVs). The
display is switched to that size while you play and back afterwards.

To change it, use the game's own **Options > Video**, then quit and start the game again: `play.sh`
reads the size from your player profile. If the picture fills only a corner of the screen in a
battle, the size saved in the profile does not match the display; choose one your display offers in
Options > Video.

A new profile starts with low graphics settings, which is what the frame rates were measured with.
On a Pi 5 there is room for more: with View Distance and LOD Distance at maximum, water and
particles on Medium and shadows on High it ran at about 50 FPS; 1920x1080 with low settings at
40-45.

## Options

| `play.sh` | |
|---|---|
| (none) | Full screen. |
| `--fps` | Mesa's frame-rate counter in the top-left corner. |

| `setup.sh` | |
|---|---|
| `--installer DIR` | Folder with the GOG installer. |
| `--home DIR` | Game home (default `~/swbf`). |
| `--jobs N` | Parallel build jobs (default 3). |
| `--allow-upgrades` | Continue if apt would upgrade or remove packages (default: stop and show them). |
| `--no-desktop` | No shortcut. |
| `--check` | Only check. |

## apt packages the setup installs (only those missing)

`innoextract tmux curl ca-certificates xz-utils patch git python3 wlr-randr gcc libc6-dev make flex
bison pkg-config binutils`, plus the runtime libraries Hangover's Wine package depends on. The
uninstaller leaves them (other programs may use them); remove them with apt yourself if you want.

## Updating from an earlier version

Get the new version of this folder and run its `scripts/pi/setup.sh` again (no `--installer` needed).
It keeps the game, your saves and settings, and rebuilds only what changed (1.5 minutes on a Pi 5).

## Known issues

- **A battle fills only a corner of the screen:** see [Resolution and graphics](#resolution-and-graphics).
- **On a Pi 4** the game averages about 30 FPS at 1280x800; heavy moments in large battles drop
  below 20.
- A short stutter (about 2 seconds) was seen once in three 10-minute battles on a Pi 5; the cause is
  not known.
- Not tested: multiplayer and the two story campaigns. Instant Action and Galactic Conquest (with
  saving and loading) were. The intro movies are skipped.
- If the game ever hangs, this closes it and restores the display:

  ```bash
  WINEPREFIX=~/swbf/prefixes/hangover ~/swbf/hangover/usr/bin/wineserver -k
  ```

## Removing it

`~/swbf/scripts/pi/uninstall.sh` removes `~/swbf` (the game, your profiles and saves, the Wine
prefix and everything the setup built) and the shortcut, after asking (`--check` only lists). apt
packages stay.
