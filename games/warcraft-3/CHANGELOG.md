# Changelog — Warcraft III: Reign of Chaos wrapper

Versions are the wrapper's own (`game.json` → `wrapper.version`). Each entry names the disc and
patch it was tested against.

## 0.1.1 — 2026-12-12 (preliminary)

Test results only; the scripts are those of 0.1.0. Same disc and patch.

- Setup and play tested on a Pi 5 (8 GB, Debian 13, 4 KB-page kernel, 1920x1080) from an empty game
  home: Blizzard's installer opened, with the same stand-in as below for clicking through it; the
  result is file for file the same as the install made by hand there. No packages were added.
- Played there with `play.sh`: menu, Prologue movie with sound (24 frames per second) and skipping it,
  first mission, save, load, Quit, refusal of a second copy, stopping the script, `uninstall.sh`.
  Last Night Elf battle: 57.3, 57.8, 57.9 and 56.8 FPS in four 50-second windows, lowest 50.4.
- **Still not tested:** one run of `setup.sh` with a person typing the CD key, a human play-test, a
  long session, a Pi that never had the game, other languages, The Frozen Throne, multiplayer.

## 0.1.0 — 2026-12-12 (preliminary)

First published version, status `in-progress`. Retail CD (2002, installer 1.00C, volume label
`WARCRAFT_III`) with Blizzard's `War3ROC_127b_English.exe` (game version 1.27.1.7085).

- `setup.sh` (setup interface 1): private Hangover 11.16 with FEX, Blizzard's own installer (the
  user clicks through it and types the CD key), the 1.27b patch, LAV Filters 0.74.1 for the movies,
  shortcuts. On a Pi 4 it starts the game with low detail settings.
- `play.sh [--fps]`: full screen with the game's OpenGL renderer; the display mode is left alone.
  It keeps the game's frame-buffer lock off: the game switches it back on after its first start, and
  it costs speed.
- Setup tested on a Pi 4 (4 GB, Debian 13, 1920x1080) in an empty game home, beside an older
  install: every step, Blizzard's installer closed too early (exit 3) and resumed, a second run,
  an existing install without markers, `uninstall.sh`. **One part was replaced in that test:** a
  copy of an unpatched 1.00 install stood in for clicking through Blizzard's installer, which opened
  normally. The result is file for file the same as the install made by hand in the workshop, where
  a person did go through that installer, on a Pi 4 and on a Pi 5.
- Played on that Pi 4 with this `play.sh`: menu, Prologue movie (24 frames per second) and skipping
  it, first mission, save, load, Quit, a 16:9 resolution, refusal of a second copy, and stopping the
  script closes the game.
- Measured in the workshop, same settings, last Night Elf battle: Pi 5 56-58 FPS (lowest 48.4) at
  1920x1080; Pi 4 about 27 (lowest 15.9) at 2240x1400. Movies with sound on both.
- **Not tested:** this `setup.sh` and `play.sh` on a Pi 5; save and load on a Pi 5; the setup on a
  Pi that never had the game; other languages; a human play-test; a long session; The Frozen Throne;
  multiplayer.
