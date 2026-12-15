# Third-party software and content

The MIT license in [LICENSE](../../LICENSE) covers only this project's own work: the scripts, the
configuration files, the documentation and `tools/d3d9nosync`.

This project mostly glues together other people's work, and that work keeps its own license.
**Check the license of each project below yourself before you reuse, modify or redistribute
anything.** The summaries here are a pointer, not legal advice, and licenses can change between
versions.

## Downloaded or installed by the setup script (not stored in this repo)

| Component | Where it comes from | License (check the source) |
|---|---|---|
| Hangover 11.16 (`hangover-wine` and `hangover-libwow64fex` packages, unpacked into `<home>/hangover`, not installed as the system Wine); contains Wine and FEX | https://github.com/AndreRH/hangover/releases (tag `hangover-11.16`, `hangover_11.16_debian13_trixie_arm64.tar`, SHA-256 pinned in `setup.sh`) | Wine: LGPL 2.1 or later; FEX: MIT; Hangover's own parts: see its repository |
| Hangover's Wine source, tag `hangover-11.16` (commit `628d1aeb`), cloned to build one file | https://github.com/AndreRH/wine | LGPL 2.1 or later (Wine); bundled libraries in `libs/` under their own licenses (vkd3d: LGPL 2.1 or later, others as listed in each folder) |
| llvm-mingw 20261117, the compiler for the 32-bit DLLs, unpacked into `<home>/tools` | https://github.com/mstorsjo/llvm-mingw/releases (SHA-256 pinned in `setup.sh`) | Apache 2.0 with LLVM exception (LLVM); mingw-w64 parts under their own licenses (ZPL, public domain, others) |
| Debian / Raspberry Pi OS packages: `innoextract tmux curl ca-certificates xz-utils patch git python3 wlr-randr gcc libc6-dev make flex bison pkg-config binutils`, and the runtime libraries `hangover-wine` depends on | apt | Each package's license is in `/usr/share/doc/<package>/copyright` on the Pi. |

## Stored in this repo but not covered by the MIT license

| Path | What it is | License |
|---|---|---|
| `patches/wine-hangover-11.16-swbf2.patch` | Changes to Wine's `wined3d` (`dlls/wined3d` of the Hangover 11.16 source), a buffer change switched on by `WINE_D3D_HEAP_UPLOAD` (based on the patch of the Rise of Nations, Empire Earth and Star Wars: Battlefront wrappers, here keeping partial buffer updates from waiting for the GPU), a fix that enables the OpenGL alpha test, and a change that keeps the bound framebuffer for depth-only clears | A modification of Wine, so Wine's license: LGPL 2.1 or later. |

## Built on your Pi

With llvm-mingw, in `<home>/build`:

| File | From | Goes to |
|---|---|---|
| `wined3d.dll` (32-bit) | Hangover's Wine source with the patch above; a modified Wine binary under the LGPL 2.1 or later | `<home>/hangover/usr/lib/wine/i386-windows/` (Hangover's original is kept as `<home>/hangover/wined3d.dll.hangover-11.16`) |
| `d3d9.dll` (32-bit) | `tools/d3d9nosync/d3d9nosync.c` of this project (MIT); linked with mingw-w64's runtime | `<home>/game/GameData/` |

If you copy a set-up game home or a disk image to someone else, you are distributing these
binaries (with the duty to offer Wine's source) and the game, which you may not.

## Not included

Nothing you need to get yourself apart from the game.

## Changes to the game folder

The game is unpacked from your installer into `<home>/game` and its own files are not modified. The
setup adds one file, `GameData/d3d9.dll` (above; the game ships none), and an empty
`GameData/SaveGames` folder. It writes the one registry value that GOG's installer writes (the
game's language) into the game's own Wine prefix (`<home>/prefixes/hangover`). The shortcut's picture (`<home>/icon.png`) is taken out of
GOG's icon file in your installer, so no game artwork is in this repository.

## The game

**Star Wars: Battlefront II (Classic, 2005)** is a commercial game by Pandemic Studios, first
published by LucasArts, and sold by GOG. It is **not** included here and must be bought separately. The setup
only unpacks your own copy of the GOG offline installer. "Star Wars" and "Battlefront" are
trademarks of their owners. This project is not affiliated with or endorsed by them.
