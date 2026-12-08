# Changelog — Cossacks: The Art of War wrapper

Versions are the wrapper's own (`game.json` → `wrapper.version`). Each entry names the GOG
build it was tested against.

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
