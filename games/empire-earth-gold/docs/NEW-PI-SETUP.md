# Setting up Empire Earth Gold Edition on a Raspberry Pi

**Beta (wrapper 0.9.0).** The setup is the one the working Pi 4 uses. The game is playable
there, but large battles are slow (about 9 FPS) and there is a rare freeze when you select units
(see [Known issues](#known-issues)).

One script, [`scripts/pi/setup.sh`](../scripts/pi/setup.sh), sets up:

- a **private copy of Hangover 11.16** (Wine for ARM with the FEX emulator for 32-bit x86
  programs) in `~/eeg/hangover`. Your system's Wine, if any, is not touched;
- **five Wine files rebuilt** from Hangover's own source with this project's patch
  ([`patches/wine-hangover-11.16-eeg.patch`](../patches/wine-hangover-11.16-eeg.patch)): faster
  DirectDraw/Direct3D paths for this game and a fix for Wine's Wayland driver. Every change is
  switched on by an environment variable in `config/profile-play.env`;
- the game, unpacked from your GOG installer with `innoextract`;
- a Wine prefix with Microsoft's DirectMusic DLLs (`winetricks`; Wine's own crashed when a saved
  game was loaded a second time) and the tested video settings;
- desktop shortcuts and `scripts/pi/play.sh`.

Budget about 15 minutes on a Pi 4 (the Wine build about 10), plus the apt installs on a new Pi.

## What you need

| | |
|---|---|
| Pi | Raspberry Pi 4 (tested, 4 GB). A Pi 5 has never been tried; it needs the 4 KB-page kernel (the script says how). |
| OS | 64-bit Raspberry Pi OS (or Debian) **13 "trixie"** with the normal desktop. Hangover's package is built for trixie; the script refuses anything else. |
| Display | A monitor and the desktop logged in. The game runs on **Wine's Wayland driver**, so it needs the Wayland desktop (labwc, the Raspberry Pi OS default). |
| Disk | 10 GB free in your home folder (about 7 GB stay used; the build tree, about 1 GB, can be deleted afterwards). |
| Network | Internet on the Pi. Downloads: Hangover's release (GitHub, SHA-256 pinned), llvm-mingw (GitHub, SHA-256 pinned), Hangover's Wine source (`git clone` of tag `hangover-11.16`, commit checked), Microsoft's DirectX redistributables (through `winetricks`). |
| Game | Your own **Empire Earth Gold Edition** from GOG as the **offline backup installer**: one file, `setup_empire_earth_gold_2.0.0.2974_gog_v3_(78415).exe` (667 MB) was tested. |
| Account | A normal user with sudo (asked once, for apt). |

## Steps

1. Copy the installer to the Pi, for example into `~/gog`.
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
   (markers in `~/eeg/.setup/`).

5. Start **Empire Earth** from the desktop or app menu, or `~/eeg/scripts/pi/play.sh`.

## Options

| `play.sh` | |
|---|---|
| (none) | Full screen; the desktop scales the game's 800x600 to the display. |
| `--fps` | Mesa's frame-rate counter in the top-left corner (it counts buffer swaps, which is higher than the game's frame rate while the mouse moves). |
| `--no-overlay` | Without the GDI overlay: slower with units selected, but without its rare freeze. Also a shortcut, "Empire Earth (no overlay)". |

| `setup.sh` | |
|---|---|
| `--installer DIR` | Folder with the GOG installer. |
| `--home DIR` | Game home (default `~/eeg`). |
| `--jobs N` | Parallel build jobs (default 3). |
| `--allow-upgrades` | Continue if apt would upgrade or remove packages (default: stop and show them). |
| `--no-desktop` | No shortcuts. |
| `--check` | Only check. |

## apt packages the setup installs (only those missing)

`innoextract tmux curl ca-certificates xz-utils patch git winetricks cabextract python3 gcc
libc6-dev make flex bison pkg-config binutils libx11-dev libegl-dev libgl-dev libwayland-dev libxkbcommon-dev
libxkbregistry-dev`, plus the runtime libraries Hangover's Wine package depends on. The
uninstaller leaves them (other programs may use them); remove them with apt yourself if you want.
On a Pi that is behind on updates, installing `libc6-dev` can require a newer `libc6`; the setup
then stops and lists it, and you decide (`--allow-upgrades`, or update the Pi yourself first).

## Known issues

- **Rare freeze when selecting units** with the default settings (the GDI overlay; seen once in
  six play sessions on the development Pi, cause not found yet). Save often. To close a frozen
  game, run this on the Pi, then use `play.sh --no-overlay` (the "no overlay" shortcut):

  ```bash
  WINEPREFIX=~/eeg/prefixes/hangover ~/eeg/hangover/usr/bin/wineserver -k
  ```
- **Large battles are slow** (about 9 FPS on a Pi 4). In 46 minutes of ordinary play the average
  was 25 FPS.
- **The game crashes in its own code when you quit.** The setup makes Wine end it quietly; you
  see nothing. Save before you quit, as in any game.
- Only the base game was tested. *The Art of Conquest* (`EE-AOC.exe`) is unpacked too, but
  `play.sh` does not start it.

## Removing it

`~/eeg/scripts/pi/uninstall.sh` removes `~/eeg` (the game, your saves and settings, the Wine
prefix and everything the setup built) and the shortcuts, after asking (`--check` only lists).
apt packages stay.
