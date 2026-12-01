# Changelog — Empire Earth Gold Edition wrapper

Versions are the wrapper's own (`game.json` → `wrapper.version`). Each entry names the GOG
build it was tested against.

## 0.9.0 — 2026-12-01 (beta)

First version meant for others to try; status `playable`. GOG offline installer 2.0.0.2974,
build `78415`.

- Fixed: `setup.sh` now installs `libc6-dev` and `python3` by name. With apt's recommended
  packages off, nothing in the old list pulled in the C library headers, so the Wine build would
  have failed on a Pi that did not already have them. Found with a read-only check: apt's own
  resolution of the list on an empty package database against every system header and library the
  native part of the build reads.
- Performance record from real play: 46 minutes in game, mean and median 25 FPS (5th percentile
  17, 95th 35), no freeze; the player judged it playable on a Pi 4 (`rating`).
- `depends_on` emptied: it listed builds from dropped experiments that the wrapper does not use.
- No change to the Wine patch, the settings or the launcher since 0.1.0.
- Release test: this folder's `setup.sh` into an empty game home on the development Pi 4 (exit 0,
  about 17 minutes; apt packages already present there, so installing them on a new Pi is still
  untested), then its `play.sh`: main menu, a random map, the town center selected (unit panel
  drawn through the overlay), a save over a copied test save, two loads in a row, and a quit
  through the game's menus. No page fault, no lock wait, no Wine process left. Driven with a
  virtual mouse; sound was not checked in this run, and `--no-overlay` and the shortcuts were not
  run.

## 0.1.0 — 2026-11-29 (preliminary)

First published version, status `in-progress`. GOG offline installer 2.0.0.2974, build `78415`.

- `setup.sh`: private Hangover 11.16 (official release, SHA-256 pinned) in the game home; Hangover's
  Wine source (tag `hangover-11.16`, commit checked) with `patches/wine-hangover-11.16-eeg.patch`;
  `opengl32.so` and `winewayland.so` (gcc) and the i386 `wined3d.dll`, `ddraw.dll`, `opengl32.dll`
  (llvm-mingw 20261117, SHA-256 pinned) built and copied into the private copy; game unpacked with
  innoextract; prefix with Microsoft's DirectMusic (winetricks), the tested video settings and an
  empty crash debugger (workshop experiment 102).
- `play.sh`: Wine's Wayland driver, full screen; `--fps`, `--no-overlay`.
- `config/profile-play.env` = workshop profile-56 (experiments 101-102) without the measurement
  counter `WINE_DDRAW_STATS`. Profile-56 itself was played by a person on the development Pi
  (sound fixed, clean exit); its overlay froze once on unit selection in five sessions.
- The combined patch is the development Pi's patched source tree (all changes switched off unless
  their environment variable is set), without the unused `kernelbase` counter.
- Tested: `setup.sh` into a clean game home on the development Pi 4 (exit 0, 14 minutes; all apt
  packages were already installed there, so the apt list is untested on a new Pi), then a short
  play session from that home (human: "The game ran well").
