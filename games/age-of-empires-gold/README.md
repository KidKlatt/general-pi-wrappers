# Age of Empires: Gold Edition on a Raspberry Pi 4

Runs your retail CD ISO of **Age of Empires: Gold Edition** (*Age of Empires* `1.0b` + *The Rise of Rome* `1.0`) on a Raspberry Pi 4 through Hangover 11.16 with its FEX x86 emulator (`libwow64fex.dll`) and `cnc-ddraw`. **You need your own copy of the game** (`AOE.ISO`); nothing from the game is in this repository and neither `EMPIRES.EXE` nor `EMPIRESX.EXE` is modified in `general-pi-wrappers`.

Measured on a Pi 4 (4 GB): **59.78 FPS average** (`43.21` FPS low at match-end Achievements transition) across a 15-minute 4-player Death Match at true `1280×720` 16:9 with optional UPatch HD, or **58.37 FPS average** at vanilla `1024×768` stretched to 16:9. Saving, loading, audio, and menu Exit work cleanly.

## Setup

On the Pi (64-bit Raspberry Pi OS / Debian 13 "trixie"), from a copy of this folder, with your retail disc image `AOE.ISO` (`282,060,800` B, SHA-256 `ea597eccd30cbc9ad600a8f91f516c0a6a5474bfe0f945726bd2028fd3d3bbab`) in a folder such as `~/aoe-iso`:

```sh
scripts/pi/setup.sh --installer ~/aoe-iso
```

It installs `7zip`, `imagemagick`, `xdotool`, `bubblewrap`, `xvfb`, `innoextract`, `curl`, and `ca-certificates` if missing, and Hangover 11.16 with its FEX back-end (`hangover-wine`, `hangover-libwow64fex`) from the official release if absent (`apt-get -s` simulates first and stops if any installed package would be upgraded or removed unless you add `--allow-upgrades`). It extracts `AOE.ISO` into `~/aoeg` (`--home DIR` for another location), creates the `winxp` prefix, launches `AOESETUP.EXE` once so you can run the graphical **FULL** install into the default `C:\Program Files (x86)\Microsoft Games\Age of Empires` path, keeps a hard-linked clean backup `game.pristine`, installs `cnc-ddraw` 7.1.0.0, sets `ShowCrashDialog=0` for clean menu Exit, extracts the PE icon, and installs an **Age of Empires Gold** shortcut (`~/.local/share/applications` and `~/Desktop` if present; `--no-desktop` skips it).

`--check` runs only the prerequisite and ISO checks and changes nothing; exit code `3` (`NEEDS YOU: ...`) means it stopped on something you need to provide or approve.

### True 16:9 with UPatch HD 1.2 (Release 4) (optional)

Vanilla *The Rise of Rome* runs up to `1024×768` (4:3, stretched across 16:9 by `cnc-ddraw` unless `--fit` or `--window` is passed). **UPatch HD 1.2 (Release 4)** (`UPatch_HD_1.2-R4.1.zip` from `https://upatch-hd.weebly.com/download.html`) adds native `1280×720` true 16:9 for *The Rise of Rome* (`EMPIRESX.EXE`).

UPatch HD's terms prohibit redistributing it, so it is **not** included or downloaded automatically. If you place your own `UPatch_HD_1.2-R4.1.zip` alongside `AOE.ISO` before running `setup.sh --installer ~/aoe-iso`, setup unpacks the pre-built `1280×720` target inside the bubblewrap sandbox (`scripts/pi/sandbox.sh`, `--unshare-all`, no network) and configures `cnc-ddraw` with `maintas=true`. You can also toggle it any time after setup:

```sh
~/aoeg/scripts/pi/apply-upatch.sh install ~/aoe-iso/UPatch_HD_1.2-R4.1.zip
~/aoeg/scripts/pi/apply-upatch.sh remove
```

| File | Purpose |
|---|---|
| `scripts/pi/setup.sh` | Whole setup (`setup_interface` v1, see above) |
| `scripts/pi/play.sh [--fps] [--fit\|--window] [--base]` | Starts the game; used by the desktop shortcut |
| `scripts/pi/uninstall.sh` | Removes the game home (game, saves, Wine prefix) and shortcuts; asks first (`--check` lists, `--yes` skips prompt); apt packages stay |
| `scripts/pi/install-cnc-ddraw.sh` | Downloads `cnc-ddraw` 7.1.0.0 (SHA-256 verified) and installs it with `config/cnc-ddraw/ddraw.ini` |
| `scripts/pi/apply-upatch.sh install\|remove [archive]` | Applies or removes optional `1280×720` UPatch HD inside `sandbox.sh` |
| `scripts/pi/sandbox.sh` | Runs untrusted community patcher extraction inside bubblewrap |
| `config/pi4-aoeg.env` | Device and game settings (`GAME_DIR`, `GAME_EXE`) |
| `config/track-hangover.env` | Hangover paths, relocatable prefix, FEX back-end (`libwow64fex.dll`) |
| `config/profile-play.env` | Profile used by `play.sh` (`NOSTARTUP`, `WINEDLLOVERRIDES="mscoree=;winegstreamer="`) |
| `config/desktop/Age-of-Empires-Gold.desktop` | Shortcut template (`@GAME_HOME@` filled by `setup.sh`) |
| `docs/NEW-PI-SETUP.md` | Prerequisites, manual CLI usage, and removal guide |
| `THIRD-PARTY-NOTICES.md` | Third-party licenses and UPatch HD non-redistribution notice |

## License

The scripts, configuration, and docs here are MIT ([LICENSE](../../LICENSE)). `cnc-ddraw` (MIT), Hangover/Wine (LGPL 2.1+), and FEX (MIT) keep their own licenses and are downloaded during setup rather than stored here. **Age of Empires: Gold Edition** is a commercial game and is not included. See [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).
