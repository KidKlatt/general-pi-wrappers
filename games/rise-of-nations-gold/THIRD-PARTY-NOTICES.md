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
| Hangover 11.16 (`hangover-wine` and `hangover-libwow64fex` packages, unpacked into `<home>/hangover`, not installed as the system Wine); contains Wine and FEX | https://github.com/AndreRH/hangover/releases (tag `hangover-11.16`, SHA-256 pinned in `setup.sh`) | Wine: LGPL 2.1 or later; FEX: MIT; Hangover's own parts: see its repository |
| Hangover's Wine source, tag `hangover-11.16` (commit `628d1aeb`), cloned to build five files | https://github.com/AndreRH/wine | LGPL 2.1 or later (Wine); bundled libraries in `libs/` under their own licenses |
| llvm-mingw 20261117, the compiler for the 32-bit Wine DLLs, unpacked into `<home>/tools` | https://github.com/mstorsjo/llvm-mingw/releases (SHA-256 pinned in `setup.sh`) | Apache 2.0 with LLVM exception (LLVM); mingw-w64 parts under their own licenses |
| Microsoft core fonts (Arial, Times New Roman, Verdana and others), installed into the game's Wine prefix by `winetricks` | https://github.com/pushcx/corefonts, via winetricks; cached in `<home>/cache/winetricks` | Microsoft's core fonts EULA; winetricks: LGPL 2.1 or later |
| Debian / Raspberry Pi OS packages: `7zip tmux curl ca-certificates xz-utils patch git winetricks cabextract python3 wlr-randr gcc libc6-dev make flex bison pkg-config binutils libx11-dev libegl-dev libgl-dev libwayland-dev libxkbcommon-dev libxkbregistry-dev`, and the runtime libraries `hangover-wine` depends on | apt | Each package's license is in `/usr/share/doc/<package>/copyright` on the Pi. |

## Stored in this repo but not covered by the MIT license

| Path | What it is | License |
|---|---|---|
| `patches/wine-hangover-11.16-ron.patch` | Changes to Wine's `wined3d`, `opengl32`, Wayland driver and `wineserver` (Hangover 11.16 source), each behind an environment variable. Most of it is shared with the Empire Earth wrapper. | A modification of Wine, so Wine's license: LGPL 2.1 or later. |

## Built on your Pi

From Hangover's Wine source with the patch above, in `<home>/build`, and copied into the private
Hangover copy (Hangover's originals are kept beside it as `<home>/hangover/*.hangover-11.16`):

| File in `<home>/hangover/usr/` | Compiler |
|---|---|
| `lib/wine/aarch64-unix/opengl32.so`, `lib/wine/aarch64-unix/winewayland.so`, `bin/wineserver` | the Pi's gcc |
| `lib/wine/i386-windows/wined3d.dll`, `lib/wine/i386-windows/opengl32.dll` | llvm-mingw |

These are modified Wine binaries under the LGPL 2.1 or later. If you copy a set-up game home or a
disk image to someone else, you are distributing these binaries (with the duty to offer their
source) and the game, which you may not.

## Not included: you supply it

- Images of the two discs of your own copy of the game.
- A patched `nations.exe` and `patriots.exe`.

Both are required. The setup does not contain, download or create them.

## Changes to the game folder

The setup unpacks both discs into `<home>/game`, uses your two patched executables in place of the
discs' own, and adds these files from disc 1, as the disc's own installer would: `mgspid.dll`,
`mgspidx.dll`, `PidGen.dll`, `PidGenx.dll`, `EBUEula.dll`, `Eulaxp1.dll`, `eulaxp1.rtf` (Microsoft's
product key and licence dialogs) and `mfc42.dll`, `msvcrt.dll` (Visual C++ 6 runtime, from
`redist/vcredist.exe`). MSXML 4 and the disc's fonts go into the game's Wine prefix, together with
the install path in the registry and the tested settings in `rise2.ini`.

## The game

**Rise of Nations: Gold Edition** is a commercial game by Big Huge Games, published by Microsoft
Game Studios. It is **not** included here. "Rise of Nations" is a trademark of its owner. This
project is not affiliated with or endorsed by them.
