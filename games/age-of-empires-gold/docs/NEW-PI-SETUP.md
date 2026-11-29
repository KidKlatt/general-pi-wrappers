# Setting up Age of Empires: Gold Edition on a new Raspberry Pi

One script, [`scripts/pi/setup.sh`](../scripts/pi/setup.sh), reproduces the working Pi 4 setup:
Hangover 11.16 with its FEX back-end (`libwow64fex.dll`), `cnc-ddraw` 7.1.0.0 OpenGL scaling,
and optional **UPatch HD 1.2 (Release 4)** (`1280×720` true 16:9).

## What you need

| | |
|---|---|
| Pi | Raspberry Pi 4 (tested, 4 GB). Raspberry Pi 5 requires a 4 KB-page kernel (`kernel=kernel8.img`). |
| OS | 64-bit Raspberry Pi OS / Debian 13 "trixie" (`aarch64`, 4 KB pages, `labwc` + Xwayland). |
| Display | HDMI display logged into desktop (`DISPLAY=:0`). |
| Disk | ~3 GB free in your home folder. |
| Network | GitHub (Hangover 11.16 and `cnc-ddraw` 7.1.0.0 official releases) and Debian/RPi OS apt mirrors. |
| Game | Your own **Age of Empires: Gold Edition** disc image `AOE.ISO` (`282,060,800` B, SHA-256 `ea597eccd30cbc9ad600a8f91f516c0a6a5474bfe0f945726bd2028fd3d3bbab`). |
| Optional 16:9 | Your own download of `UPatch_HD_1.2-R4.1.zip` (`https://upatch-hd.weebly.com/download.html`), placed alongside `AOE.ISO` if you want true `1280×720` 16:9 for *The Rise of Rome*. |
| Account | A user with `sudo` (only used by apt if required packages are missing). |

## Steps

1. Copy the project wrapper folder onto the Pi and put `AOE.ISO` (and optionally `UPatch_HD_1.2-R4.1.zip`) in a folder such as `~/aoe-iso/`.
2. Check prerequisites without changing anything:
   ```sh
   scripts/pi/setup.sh --installer ~/aoe-iso --check
   ```
3. Run setup (on a fresh Pi, complete the graphical `AOESETUP.EXE` **FULL** install into the default path `C:\Program Files (x86)\Microsoft Games\Age of Empires` and exit the installer):
   ```sh
   scripts/pi/setup.sh --installer ~/aoe-iso
   ```
4. Launch from the **Age of Empires Gold** desktop shortcut, or from a terminal:
   - Default (full screen: true `1280×720` 16:9 with UPatch HD, or stretched `1024×768` vanilla):
     `~/aoeg/scripts/pi/play.sh`
   - Base *Age of Empires* (`1.0b`):
     `~/aoeg/scripts/pi/play.sh --base`
   - 4:3 pillarboxed full screen (`EmulateModeset=Y`, Wine built-in DirectDraw):
     `~/aoeg/scripts/pi/play.sh --fit`
   - Windowed mode / FPS counter:
     `~/aoeg/scripts/pi/play.sh --window` or `--fps`

## Installed packages & removal

Setup installs only missing packages via apt (`7zip`, `imagemagick`, `xdotool`, `bubblewrap`, `xvfb`,
`innoextract`, `curl`, `ca-certificates`, plus `hangover-wine` `11.16` and `hangover-libwow64fex`
if absent), first running `apt-get -s` to verify no installed packages are upgraded or removed.

To remove the game, its Wine prefix, saves, and desktop shortcuts cleanly (leaving shared apt
packages intact):

```sh
~/aoeg/scripts/pi/uninstall.sh
```
