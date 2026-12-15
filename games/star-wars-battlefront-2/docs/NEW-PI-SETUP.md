# Setting up Star Wars: Battlefront II (Classic, 2005) on a Raspberry Pi

One script, [`scripts/pi/setup.sh`](../scripts/pi/setup.sh), sets up:

- a **private copy of Hangover 11.16** (Wine for ARM with the FEX emulator for 32-bit x86
  programs) in `~/swbf2/hangover`. Your system's Wine, if any, is not touched;
- **one Wine file rebuilt** from Hangover's own source with this project's patch
  ([`patches/wine-hangover-11.16-swbf2.patch`](../patches/wine-hangover-11.16-swbf2.patch)):
  Direct3D fills its buffers without waiting for the graphics chip, leaves and fences are cut out
  instead of drawn as solid squares, and depth clears in the middle of a frame stay cheap;
- a small **Direct3D 9 wrapper** ([`tools/d3d9nosync`](../tools/d3d9nosync/d3d9nosync.c)), built on
  the Pi and put next to the game's executable. It stops the game from waiting for the graphics
  chip after every frame, saves the chip some needless full-screen passes, and makes the lock the
  game takes about 30,000 times a second while loading cheap (loads take 5 seconds instead of 45);
- the game, unpacked from your GOG installer with `innoextract`;
- a Wine prefix with the registry value GOG's installer writes;
- a desktop shortcut and `scripts/pi/play.sh`.

## What you need

| | |
|---|---|
| Pi | Raspberry Pi 5 (tested, 8 GB). Not a Pi 4: the game is borderline there, so it is not supported. A Pi 5 needs the 4 KB-page kernel (the script says how). |
| OS | 64-bit Raspberry Pi OS (or Debian) **13 "trixie"** with the normal desktop (labwc/Wayland). Hangover's package is built for trixie; the script refuses anything else. |
| Display | A monitor and the desktop logged in. |
| Disk | 16 GB free in your home folder (about 14 GB stay used; `build/`, `downloads/` and the compiler in `tools/llvm-mingw-*`, about 1.5 GB, can be deleted afterwards). The installer itself is another 6.7 GB, wherever you keep it. |
| Network | Internet on the Pi. Downloads: Hangover's release and llvm-mingw (GitHub, SHA-256 pinned), Hangover's Wine source (`git clone` of tag `hangover-11.16`, commit checked). |
| Game | Your own **STAR WARS Battlefront II** from GOG as the **offline backup installer**, three files: `setup_star_wars_battlefront_ii_1.1_(10935).exe`, `...-1.bin` and `...-2.bin` (6.7 GB). |
| Account | A normal user with sudo (for apt). |

## Steps

1. Copy all three installer files to the Pi, for example into `~/gog`.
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
   (markers in `~/swbf2/.setup/`).

5. Start **Star Wars: Battlefront II** from the desktop or app menu, or `~/swbf2/scripts/pi/play.sh`.
   The first start asks you to create a player profile.
6. **Set the graphics to Low:** Options > Video. A new profile starts with everything on High, which
   runs at under 10 FPS on Endor. The frame rates in the README were measured on Low.

## Resolution and graphics

The game starts at **1280x800** (1280x720 or another nearby size on a display without that mode).
The display is switched to that size while you play and back afterwards.

To change it, use the game's own **Options > Video**, then quit and start the game again: `play.sh`
reads the size from your newest player profile. If the picture fills only a corner of the screen,
the size saved in the profile does not match the display; choose one your display offers in
Options > Video.

## Options

| `play.sh` | |
|---|---|
| (none) | Full screen. |
| `--fps` | Mesa's frame-rate counter in the top-left corner. |

| `setup.sh` | |
|---|---|
| `--installer DIR` | Folder with the GOG installer. |
| `--home DIR` | Game home (default `~/swbf2`). |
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
It keeps the game, your profiles and saves, and rebuilds only what changed.

## Known issues

- **A new player profile is on High graphics:** set Low in Options > Video (step 6).
- **A battle fills only a corner of the screen:** see [Resolution and graphics](#resolution-and-graphics).
- Endor, the forest map, is the heaviest: about 49 FPS while moving, 41 at worst in a 10-minute battle.
- Tested: Instant Action, Galactic Conquest with saving and loading, a space battle (Space Yavin, 80 FPS)
  and Hero Assault (Mos Eisley, 59-69 FPS). Not tested yet: the story campaign, multiplayer,
  higher graphics settings. The intro movies are skipped.
- If the game ever hangs, this closes it and restores the display:

  ```bash
  WINEPREFIX=~/swbf2/prefixes/hangover ~/swbf2/hangover/usr/bin/wineserver -k
  ```

## Removing it

`~/swbf2/scripts/pi/uninstall.sh` removes `~/swbf2` (the game, your profiles and saves, the Wine
prefix and everything the setup built) and the shortcut, after asking (`--check` only lists). apt
packages stay.
