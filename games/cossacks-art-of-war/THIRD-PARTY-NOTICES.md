# Third-party software and content

The MIT license in [LICENSE](../../LICENSE) covers only this project's own work: the scripts, the
configuration files (including `config/cnc-ddraw/ddraw.ini`) and the documentation.

This project glues together other people's work, and that work keeps its own license. **Check the
license of each component below yourself before you reuse, modify or redistribute anything.** The
summaries here are a pointer, not legal advice, and licenses can change between versions.

## Downloaded or installed by the setup script (not stored in this repo)

Each download is pinned and its SHA-256 checked.

| Component | Where it comes from | License (check the source) |
|---|---|---|
| Hangover 11.16 (`hangover-wine`, `hangover-wowbox64`) | https://github.com/AndreRH/hangover (official release `hangover_11.16_debian13_trixie_arm64.tar`, SHA-256 `b5493f5903ab3c05f78bf4c03b06ac0005eb26f732437748c1592fefa45e861a`), unpacked into `<game home>/hangover`, not installed as the system Wine; skipped if Hangover 11.16 with WowBox64 is already the system Wine | Hangover and its Wine are LGPL 2.1 or later; the WowBox64 back-end comes from Box64 (MIT). See the Hangover repository. |
| `cnc-ddraw` 7.1.0.0 | https://github.com/FunkyFr3sh/cnc-ddraw (`cnc-ddraw.zip`, SHA-256 `0b13ab89a64c9918189b1dadd449ef6ed3cb3b7b19cabd96d8adbd95505bb908`, installed by `scripts/pi/install-cnc-ddraw.sh`) | MIT (FunkyFr3sh). The release's `Shaders/` folder holds shaders by other authors with their own licenses; see the notes in each shader file. |
| Debian / Raspberry Pi OS packages (`innoextract`, `wlr-randr`, `imagemagick`, `curl`, `python3`, `ca-certificates`, `gcc-mingw-w64-i686`, and the libraries Hangover's Wine links against), only those missing | apt | Each package's license is in `/usr/share/doc/<package>/copyright` on the Pi. |

## Built on your Pi

`tools/mixfix` (this project's own source, MIT): a small DLL that stands in for the game's
`minmm.dll`. It contains no GSC code and loads GSC's original DLL from your copy of the game.

## Changes to the game folder

The game's own files are not modified. The setup unpacks the GOG installer's game files into
`<game home>/game` and keeps a hard-linked clean copy in `<game home>/game.pristine`. In
`<game home>/game` only:

- `mdraw.dll`, GSC's DirectDraw wrapper that `dmcr.exe` imports, is replaced by cnc-ddraw's
  `ddraw.dll`; the original is kept as `mdraw.dll.orig` (and in `game.pristine`).
  `scripts/pi/install-cnc-ddraw.sh --remove` puts it back.
- `minmm.dll`, GSC's music player and Windows sound wrapper, is renamed to `minmmgsc.dll` and stays
  in use; `tools/mixfix` takes its place and passes everything on to it except opening and closing
  the mixer. `scripts/pi/install-mixfix.sh --remove` puts it back.
- `ddraw.ini` (this project's `config/cnc-ddraw/ddraw.ini`) and cnc-ddraw's `Shaders/` folder are
  added.
- `mode.dat` (the game's resolution setting) is rewritten by `play.sh` on every start.
- The Wine prefix (`<game home>/prefixes/hangover`) gets `HKCU\Software\Wine\Drivers` `Audio=""`
  only while the game is started with `--no-sound`.

## The game

**Cossacks: The Art of War** is a commercial game developed by GSC Game World and sold by GOG. It
is **not** included here and must be bought separately. The setup only unpacks your own copy of
the GOG offline installer. "Cossacks" is a trademark of its owner. This project is not affiliated
with or endorsed by them.
