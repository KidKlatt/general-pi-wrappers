# Setting up Warcraft III: Reign of Chaos on a new Pi

## Before you start

1. 64-bit Raspberry Pi OS based on Debian 13 "trixie", with its desktop on a screen, and a keyboard
   and mouse. The script can be started over SSH, but Blizzard's installer opens on the Pi's screen.
2. On a Pi 5: `kernel=kernel8.img` in `/boot/firmware/config.txt`, then a reboot. `getconf PAGESIZE`
   must print `4096`.
3. About 8 GB free.
4. Make an image (`.iso`) of your own Reign of Chaos CD. The Frozen Throne's disc is not used.
5. Blizzard's 1.27b patch for Reign of Chaos, `War3ROC_127b_English.exe`, in the language of your
   disc (only English was tested). It is **required**: the 2002 game file on the disc has copy
   protection that does not run here, and Blizzard's 1.27b has none. The wrapper does not download
   it. If you still have it, its properties on Windows show a signature by Blizzard Entertainment,
   Inc., and its SHA-256 is in the [README](../README.md).
6. Your CD key.

Put both files in one folder on the Pi, for example `~/wc3-files`.

## Run it

```sh
scripts/pi/setup.sh --installer ~/wc3-files --check
scripts/pi/setup.sh --installer ~/wc3-files
```

| Step | What happens |
|---|---|
| 1-3 | Checks the Pi and your files, copies the scripts, installs missing helper packages |
| 4 | Downloads Hangover 11.16 (280 MB) and unpacks it inside the game home |
| 5 | Creates the game's own Wine prefix |
| 6 | Unpacks the disc image and opens **Blizzard's installer: your turn** (below) |
| 7 | Keeps a copy of the unpatched game in `game.v100` and applies the 1.27b patch; its window closes by itself |
| 8 | Downloads and installs LAV Filters 0.74.1 (12 MB), which play the movies |
| 9-10 | Writes the settings, builds the side-bar helper, adds the shortcuts |

On the test Pi 4, steps 1-6 took two and a half minutes up to Blizzard's installer, and
steps 7-10 about one and a half minutes.

### Blizzard's installer

1. Click **Install Warcraft III**.
2. Accept the license agreement.
3. Type your name and the CD key.
4. Keep the suggested folder and install.
5. When it says it is finished, you can leave its menu open: the script closes it.

The script reads only the installer's log to see that it finished. It never sees or stores the CD
key; the installer writes it into the game's own data file.

## If it stops

- `NEEDS YOU: Blizzard's installer was closed ...`: run the same command again; it goes straight
  back to the installer.
- `the patch did not finish`: run the same command again. It starts from the copy of the unpatched
  game, so the CD key is not needed again.
- Any other error: run the same command again; finished steps are skipped. The log is in
  `~/wc3/logs/`.

## If the game misbehaves

- **A movie closes the game**: see the newest `~/wc3/logs/play-wc3-*.log`. Without LAV Filters every
  campaign movie does this; `rm ~/wc3/.setup/lav.done` and run the setup again to reinstall them.
- **Slow on a Pi 4**: in *Options > Video* keep 800x600 and everything on low. High detail took the
  main menu from 51 to 38 frames per second.
- **Black bars over the picture's edges** after choosing a widescreen resolution: restart the game.
- **White bar on the left**: `~/wc3/tools/sidebars` is missing; run the setup again.
