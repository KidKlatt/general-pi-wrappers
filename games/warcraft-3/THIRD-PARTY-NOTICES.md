# Third-party software and content

The MIT license in [LICENSE](../../LICENSE) covers only this project's own work: the scripts, the
configuration files, `tools/sidebars.c` and the documentation.

This project glues together other people's work, and that work keeps its own license. **Check the
license of each component below yourself before you reuse, modify or redistribute anything.** The
summaries here are a pointer, not legal advice, and licenses can change between versions.

## Downloaded or installed by the setup script (not stored in this repo)

Each download is pinned and its SHA-256 checked.

| Component | Where it comes from | License (check the source) |
|---|---|---|
| Hangover 11.16 (`hangover-wine`, `hangover-libwow64fex`, `hangover-libarm64ecfex`) | https://github.com/AndreRH/hangover (official release `hangover_11.16_debian13_trixie_arm64.tar`, SHA-256 `b5493f5903ab3c05f78bf4c03b06ac0005eb26f732437748c1592fefa45e861a`), unpacked into `<game home>/hangover`, not installed as the system Wine | Hangover and its Wine are LGPL 2.1 or later; the two FEX libraries come from FEX-Emu (MIT). See the Hangover repository. |
| LAV Filters 0.74.1 | https://github.com/Nevcairiel/LAVFilters (official release `LAVFilters-0.74.1-Installer.exe`, SHA-256 `181e24428eaa34d0121cd53ec829c18e52d028689e12a7326f952989daa44ddb`), installed into the game's Wine prefix | GPL 2. It bundles FFmpeg libraries and other components with their own licenses; see the LAV Filters repository. |
| Debian / Raspberry Pi OS packages (`7zip`, `curl`, `ca-certificates`, `python3`, `procps`, `imagemagick`, `gcc`, `libc6-dev`, `libx11-dev`, and the libraries Hangover's Wine links against), only those missing | apt | Each package's license is in `/usr/share/doc/<package>/copyright` on the Pi. |

## Built on your Pi

`tools/sidebars` (this project's own source, MIT), linked against the system's libX11.

If you copy a set-up game home or a disk image to someone else, you are distributing these binaries
and the game, which you may not.

## Not included: what you supply

- **The disc image and CD key**: of your own retail copy.
- **`War3ROC_127b_English.exe`**: Blizzard Entertainment's official 1.27b patch, under Blizzard's
  terms. The setup neither ships nor downloads it.

## Changes to the game folder

This project does not modify the game's files itself. In the game home:

- Blizzard's installer creates the game in the Wine prefix; the setup moves it to
  `<game home>/game` and leaves a link in its place.
- Blizzard's 1.27b patch then updates the files in `<game home>/game`. The unpatched game is kept in
  `<game home>/game.v100`.
- The unpacked disc is in `<game home>/disc`, with two small files added (`.windows-label`,
  `.windows-serial`) that give Wine's drive D: its name and number.
- Game settings are in the Wine prefix's registry, not in files: `seenintromovie`=1 and `lockfb`=0,
  and on a Pi 4 low detail at 800x600, under
  `HKCU\Software\Blizzard Entertainment\Warcraft III`. The prefix reports Windows XP.

## The game

**Warcraft III: Reign of Chaos** is a commercial game by Blizzard Entertainment, sold at retail. It
is **not** included here; you need your own copy. "Warcraft" and "Blizzard Entertainment" are
trademarks of Blizzard Entertainment, Inc. This project is not affiliated with or endorsed by them.
