# Changelog — Cossacks: The Art of War wrapper

Versions are the wrapper's own (`game.json` → `wrapper.version`). Each entry names the GOG
build it was tested against.

## 0.10.0 — 2026-12-12 (beta)

Sound and music. Same GOG installer as 0.9.0. Tested on the same Pi 5.

- Sound is on. `setup.sh` run again over 0.9.0 is enough; `play.sh` switches it on at the next start.
- `PULSE_LATENCY_MSEC=60`: with Wine's default buffer the sound skipped 6-11 times in 45 seconds on
  HDMI (five starts); with 60 ms never (five starts). No measurable cost: 30 real FPS in the
  credits battle with sound.
- Fixed: opening Options a second time muted the music. The game opens the Windows mixer thousands
  of times there and Wine runs out of usable handles; `tools/mixfix` opens it once.
  The volume shown in Options is now right each time, and Exit takes about 4 seconds instead of 20.
- New option `--no-sound`.
- `setup.sh` also installs `gcc-mingw-w64-i686` if missing, to build `tools/mixfix`.
- **Not tested:** sound on a Pi 4 with these settings, and everything listed for 0.9.0.

## 0.9.0 — 2026-12-11 (beta)

First version meant for others to try; status `playable`. Same GOG installer as 0.1.0
(`setup_cossacks_art_of_war_2.1.0.13.exe`). Tested on a Pi 5 (8 GB, Debian 13, 4 KB-page kernel,
1920x1080 screen) that had never had the game.

- Fixed: on a screen mode with fewer than 768 lines (1280x720, the default on 16:9 screens with a
  Pi 4) the game stopped at start with "Display mode 1024x768x8 not found". `ddraw.ini` now sets
  `inject_resolution=1024x768`.
- Fixed: `setup.sh` would have installed Hangover as the system Wine, in conflict with a Wine that
  is already there. It now unpacks Hangover inside the game home.
- Fixed: creating the Wine prefix could wait on an invisible "install Mono/Gecko?" question.
- `play.sh --res auto` uses up to 1920 wide on a Pi 5 (no mode switch on a 1920x1080 screen) and
  1280 wide on a Pi 4, always in the screen's own shape.
- `play.sh`: the game resolution follows the switched screen mode; a start right after quitting
  waits until the old screen mode is back.
- `setup.sh` run again from a newer copy also updates `ddraw.ini`; needs about 7 GB free.
- Tested on the Pi 5: setup from nothing (about 1 minute) and again after `uninstall.sh`; main
  menu, skirmish, marching an army, save, load, the start of a campaign mission, Exit; screen mode
  put back after Exit and after a killed game; refusal of a second copy. 28-29 real FPS in the
  credits battle and 30 in a skirmish at 1920x1080; game clock at real time.
- **Not tested:** this `setup.sh` on a Pi 4, a 2240x1400 screen with the Pi 5, a late game, a human
  play-test, multiplayer, sound (off).

## 0.1.0 — 2026-12-07 (preliminary)

First published version, status `in-progress`. GOG offline installer
`setup_cossacks_art_of_war_2.1.0.13.exe` (game version 2.1.0.13; the file name carries no
installer build number).

- `setup.sh` (setup interface 1): Hangover 11.16 with WowBox64 from the official release if
  missing, game unpacked with innoextract, Wine prefix with sound off, cnc-ddraw 7.1.0.0 as
  `mdraw.dll` with this project's `ddraw.ini`, icon from the game's GOG icon, shortcut.
- `play.sh [--res auto|WxH|native] [--fps]`: borderless full screen. By default it lowers the
  display mode to 1280 wide in the screen's shape (1280x800 on 16:10) while the game runs and
  restores it afterwards, also after a crash.
- Measured in the workshop on a Pi 4 (real game frames): credits battle 24 FPS at 1280x800
  (11 at 2240x1400), live skirmish 21.8-26.6; save and load work.
- **Not yet tested:** this `setup.sh` on a Pi (the Pi was not reachable when it was written; the
  workshop setup was made step by step by hand), a campaign mission on this setup, a long
  session, a human play-test, sound.
