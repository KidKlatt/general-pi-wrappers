# Third-party software and content

The MIT license in [LICENSE](../../LICENSE) covers only this project's own work: the scripts,
configuration files (including `config/cnc-ddraw/ddraw.ini`), and documentation.

This project glues together other people's work, and that work keeps its own license. **Check the
license of each component below yourself before you reuse, modify, or redistribute anything.** The
summaries here are a pointer, not legal advice, and licenses can change between versions.

## Downloaded or installed by the setup script (not stored in this repo)

Each download is pinned and its SHA-256 checked.

| Component | Where it comes from | License (check the source) |
|---|---|---|
| Hangover 11.16 (`hangover-wine`, `hangover-libwow64fex`) | https://github.com/AndreRH/hangover (official release), already present or installed with apt | Hangover and its Wine are LGPL 2.1 or later; the FEX back-end is MIT. See the Hangover repository. |
| `cnc-ddraw` 7.1.0.0 | https://github.com/FunkyFr3sh/cnc-ddraw (`cnc-ddraw.zip`, SHA-256 `0b13ab89a64c9918189b1dadd449ef6ed3cb3b7b19cabd96d8adbd95505bb908`, installed by `scripts/pi/install-cnc-ddraw.sh`) | MIT (FunkyFr3sh). The release's `Shaders/` folder holds shaders by other authors with their own licenses; see the notes in each shader file. |
| Debian / Raspberry Pi OS packages (`7zip`, `imagemagick`, `xdotool`, `bubblewrap`, `xvfb`, `innoextract`, `curl`, `ca-certificates`) | apt | Each package's license is in `/usr/share/doc/<package>/copyright` on the Pi. |

## Not included: UPatch HD 1.2 (Release 4)

The optional true `1280x720` widescreen mode uses **UPatch HD 1.2 (Release 4)** (`UPatch_HD_1.2-R4.1.zip`,
available from https://upatch-hd.weebly.com/download.html), a closed-source community patch whose
terms prohibit redistributing UPatch HD or any parts of it without the author's permission. It is
**not** stored in this repository or redistributed: you supply your own copy locally in your
installer directory passed via `--installer DIR` alongside `AOE.ISO` (or in `~/aoeg/installer/` /
`Game Files/UPatch/`), and `scripts/pi/apply-upatch.sh` unpacks it inside the bubblewrap sandbox
(`scripts/pi/sandbox.sh`) onto a copy of `~/aoeg/game` (leaving `~/aoeg/game.pristine` unmodified).
Its terms remain its author's.

## Changes to the game folder

Neither `EMPIRES.EXE` nor `EMPIRESX.EXE` is modified, and the clean install copy stays untouched in
`~/aoeg/game.pristine`:

- `cnc-ddraw`'s `ddraw.dll`, `Shaders/` directory, and this project's `config/cnc-ddraw/ddraw.ini`
  are placed into the working game folder `~/aoeg/game/` (leaving `~/aoeg/game.pristine` unmodified).
- Wine only loads `cnc-ddraw` when `WINEDLLOVERRIDES` sets `ddraw=n` / `ddraw=n,b`; otherwise Wine
  uses its built-in DirectDraw implementation.

## The game

**Age of Empires: Gold Edition** (including *The Rise of Rome* expansion) is a commercial game by
Ensemble Studios, published by Microsoft. It is **not** included here and must be supplied from your
own retail disc / ISO image (`AOE.ISO`). "Age of Empires" and "Microsoft" are trademarks of their
owners. This project is not affiliated with or endorsed by them.
