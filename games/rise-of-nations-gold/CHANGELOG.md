# Changelog — Rise of Nations: Gold Edition wrapper

Versions are the wrapper's own (`game.json` → `wrapper.version`).

## 0.9.0 — 2026-12-11 (beta)

First published version. Base game and Thrones and Patriots, from the user's own two disc images
(RONGOLD1, RONGOLD2) and the user's own patched `nations.exe` and `patriots.exe`; all four files
are required.

- `setup.sh`: private Hangover 11.16 in the game home; `opengl32.so`, `winewayland.so`,
  `wineserver`, and the i386 `wined3d.dll` and `opengl32.dll` rebuilt with
  `patches/wine-hangover-11.16-ron.patch`; both discs unpacked and their folders merged; prefix with
  Microsoft's core fonts, the disc's fonts, MSXML 4 and the tested settings.
- `play.sh`: `--expansion`, `--fps`; falls back to 1280x768 when the saved resolution is not
  available on the display.
- `config/profile-play.env` = workshop profile-47. A person played Thrones and Patriots through
  with these settings on the development Pi 5.
- An existing game folder and Wine prefix in the game home are kept, with product keys and saves
  (tested by running the setup again over an install without its markers).
- The fallback was tested with five sizes on a 1920x1080 display.
- Tested: `setup.sh` into a clean game home on the development Pi 5 (exit 0, under 7 minutes, with
  8 of its apt packages newly installed); the unpacked game has the same files and sizes as the one
  that was played. Both games start from it and show their product key dialog; nothing after the
  key dialog was tested in that clean home. `setup.sh` was not run on a Pi 4.
