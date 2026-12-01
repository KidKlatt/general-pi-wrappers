# Third-party software and content

The MIT license in [LICENSE](../../LICENSE) covers only this project's own work: the scripts, the
configuration files and the documentation.

This project mostly glues together other people's work, and that work keeps its own license.
**Check the license of each project below yourself before you reuse, modify or redistribute
anything.** The summaries here are a pointer, not legal advice, and licenses can change between
versions.

## Downloaded or installed by the setup script (not stored in this repo)

| Component | Where it comes from | License (check the source) |
|---|---|---|
| Hangover 11.16 (`hangover-wine` and `hangover-libwow64fex` packages, unpacked into `<home>/hangover`, not installed as the system Wine); contains Wine and FEX | https://github.com/AndreRH/hangover/releases (tag `hangover-11.16`, `hangover_11.16_debian13_trixie_arm64.tar`, SHA-256 pinned in `setup.sh`) | Wine: LGPL 2.1 or later; FEX: MIT; Hangover's own parts: see its repository |
| Hangover's Wine source, tag `hangover-11.16` (commit `628d1aeb`), cloned to build five files | https://github.com/AndreRH/wine | LGPL 2.1 or later (Wine); bundled libraries in `libs/` under their own licenses (vkd3d: LGPL 2.1 or later, others as listed in each folder) |
| llvm-mingw 20261117 (clang 23.1.6), the compiler for the 32-bit Wine DLLs, unpacked into `<home>/tools` | https://github.com/mstorsjo/llvm-mingw/releases (SHA-256 pinned in `setup.sh`) | Apache 2.0 with LLVM exception (LLVM); mingw-w64 parts under their own licenses (ZPL, public domain, others) |
| Microsoft DirectMusic DLLs (dmband, dmcompos, dmime, dmloader, dmscript, dmstyle, dmsynth, dmusic, dmusic32, dswave), installed into the game's Wine prefix by `winetricks` from Microsoft's DirectX redistributables | Microsoft download servers, via winetricks (apt `winetricks`, `cabextract`); cached in `<home>/cache/winetricks` | Microsoft DirectX End-User Runtime license; winetricks: LGPL 2.1 or later |
| Debian / Raspberry Pi OS packages: `innoextract tmux curl ca-certificates xz-utils patch git winetricks cabextract python3 gcc libc6-dev make flex bison pkg-config binutils libx11-dev libegl-dev libgl-dev libwayland-dev libxkbcommon-dev libxkbregistry-dev`, and the runtime libraries `hangover-wine` depends on | apt | Each package's license is in `/usr/share/doc/<package>/copyright` on the Pi. |

## Stored in this repo but not covered by the MIT license

| Path | What it is | License |
|---|---|---|
| `patches/wine-hangover-11.16-eeg.patch` | Changes to Wine's `ddraw`, `wined3d`, `opengl32` and Wayland driver (`dlls/ddraw`, `dlls/wined3d`, `dlls/opengl32`, `dlls/winewayland.drv` of the Hangover 11.16 source), each behind an environment variable | A modification of Wine, so Wine's license: LGPL 2.1 or later. |

In the workshop the same changes are made by the patch tools in `tools/*/apply_*.py` (they carry
excerpts of the same Wine source, LGPL 2.1 or later); the wrapper ships the combined patch only.

## Built on your Pi

From Hangover's Wine source with the patch above, in `<home>/build`, and copied into the private
Hangover copy (Hangover's originals are kept beside it as `<home>/hangover/*.hangover-11.16`):

| File in `<home>/hangover/usr/lib/wine/` | Compiler |
|---|---|
| `aarch64-unix/opengl32.so`, `aarch64-unix/winewayland.so` | the Pi's gcc |
| `i386-windows/wined3d.dll`, `i386-windows/ddraw.dll`, `i386-windows/opengl32.dll` | llvm-mingw |

These are modified Wine binaries under the LGPL 2.1 or later. If you copy a set-up game home or a
disk image to someone else, you are distributing these binaries (with the duty to offer their
source) and the game, which you may not.

## Not included

Nothing you need to get yourself apart from the game.

## Changes to the game folder

None. The game is unpacked from your installer into `<home>/game` and its files are not modified.
The setup writes the game's video settings (32-bit colour, 800x600, the Direct3D renderer) and
an empty Wine crash-debugger setting into the game's own Wine prefix (`<home>/prefixes/hangover`),
not into the game folder.

## The game

**Empire Earth Gold Edition** is a commercial game by Stainless Steel Studios, published by
Rebellion, and sold by GOG. It is **not** included here and must be bought separately. The setup
only unpacks your own copy of the GOG offline installer. "Empire Earth" is a trademark of its
owner. This project is not affiliated with or endorsed by them.
