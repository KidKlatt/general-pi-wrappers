#!/usr/bin/env bash
# set-res.sh <W> <H>: tell the game which screen size it last used, so its menus fill the screen right after a
# change. Needs WINEPREFIX and WINE_CMD. (The player profile holds the size too, but it is checksummed: never edit it.)
K='HKCU\Software\LucasArts\Star Wars Battlefront\1.0'
WINEDEBUG=-all $WINE_CMD reg add "$K" /v LastResX /t REG_DWORD /d "$1" /f >/dev/null 2>&1 &&
WINEDEBUG=-all $WINE_CMD reg add "$K" /v LastResY /t REG_DWORD /d "$2" /f >/dev/null 2>&1
