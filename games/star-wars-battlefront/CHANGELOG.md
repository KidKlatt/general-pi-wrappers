# Changelog — Star Wars: Battlefront (Classic, 2004) wrapper

Versions are the wrapper's own (`game.json` → `wrapper.version`). Each entry names the GOG
build it was tested against.

## 0.9.0 — 2026-12-13 (beta)

First version; status `playable`. GOG offline installer 1.3.7.4, build `40999`.

- Private Hangover 11.16 with FEX; one Wine file (`wined3d.dll`) rebuilt with a 48-line patch, and
  the `d3d9nosync` wrapper DLL, both compiled during setup.
- `play.sh` sets the display to the resolution saved in the game's player profile (1280x800 for a
  new one, or the nearest the display offers) and restores it afterwards.
- Release test, Pi 5: `setup.sh` into an empty folder twice, a new player profile, two maps, a
  10-minute battle (average 71 FPS), a Galactic Conquest saved and loaded after a restart, quit
  through the menus, uninstall. Pi 4: `setup.sh` into an empty folder, two maps, a 10-minute battle
  (average 31 FPS), without a monitor. Driven by a script. The apt packages were already present on
  both Pis, so installing them on a new Pi is untested. The shortcut was tested with the workshop's
  copy of the game, not with one made by this setup.
