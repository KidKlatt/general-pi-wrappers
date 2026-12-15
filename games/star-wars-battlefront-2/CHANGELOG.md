# Changelog — Star Wars: Battlefront II (Classic, 2005) wrapper

Versions are the wrapper's own (`game.json` → `wrapper.version`). Each entry names the GOG
build it was tested against.

## 0.5.0 — 2026-12-14 (early beta)

First version; status `playable`. GOG offline installer 1.1, build `10935` (three files).

- Private Hangover 11.16 with FEX; one Wine file (`wined3d.dll`) rebuilt with a 186-line patch, and
  the `d3d9nosync` wrapper DLL, both compiled during setup. Starting point: the Star Wars: Battlefront
  wrapper 0.9.1.
- The Wine patch adds two fixes over Battlefront's: partial buffer updates no longer wait for the
  graphics chip, and a depth-only clear in the middle of a frame no longer switches framebuffers.
- `d3d9nosync` also makes the semaphore the game uses as a lock for its file reader cheap (in
  memory instead of a Wine server call each time): a battle loads in 5 seconds instead of 45.
- `play.sh` sets the display to the resolution saved in the newest player profile (1280x800 before
  there is one) and restores it afterwards.
- Release test, Pi 5 (8 GB): `setup.sh` into an empty folder (exit 0, under 5 minutes; apt packages were
  already present), Endor and Geonosis from that copy (66/49/49 and 80/69/73 FPS spawn/standing/moving),
  `play.sh` and uninstall; setup over the workshop install kept the player profile unchanged. Driven by a script.
- Tested later on the same setup (nothing changed): Galactic Conquest saved and loaded, a Galactic Conquest
  battle on Naboo (76-78 FPS), Space Yavin flown (80 FPS), Hero Assault on Mos Eisley as Luke (59-69 FPS).
  Not tested: the story campaign, multiplayer. A Pi 4 is not a target: the game is borderline there.
