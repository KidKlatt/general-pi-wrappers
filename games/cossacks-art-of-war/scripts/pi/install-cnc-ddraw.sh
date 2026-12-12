#!/usr/bin/env bash
# install-cnc-ddraw.sh: put cnc-ddraw (open-source DirectDraw wrapper, MIT) into the game copy
# as mdraw.dll. Cossacks' dmcr.exe imports MDRAW.DLL (GSC's wrapper, which loads the system
# DDRAW.DLL by full path), so cnc-ddraw must replace mdraw.dll; a ddraw.dll would never load.
# Source: https://github.com/FunkyFr3sh/cnc-ddraw/releases/download/v7.1.0.0/cnc-ddraw.zip
#   sha256 0b13ab89a64c9918189b1dadd449ef6ed3cb3b7b19cabd96d8adbd95505bb908
# Downloaded once (if missing) into $HOME_DIR/tools/cnc-ddraw-7.1.0.0/; refused if the hash differs.
# Settings: config/cnc-ddraw/ddraw.ini if present, otherwise cnc-ddraw's own defaults.
# Only the working game folder changes; game.pristine is hard-linked, so files are removed and
# re-created, never written in place. The GSC original stays as mdraw.dll.orig.
#   install-cnc-ddraw.sh            install
#   install-cnc-ddraw.sh --remove   restore the GSC mdraw.dll
set -eu
HOME_DIR="${CAOW_HOME:-$HOME/caow}"
GAME_DIRS="${GAME_DIRS:-game}"
URL=https://github.com/FunkyFr3sh/cnc-ddraw/releases/download/v7.1.0.0/cnc-ddraw.zip
SHA=0b13ab89a64c9918189b1dadd449ef6ed3cb3b7b19cabd96d8adbd95505bb908
T="$HOME_DIR/tools/cnc-ddraw-7.1.0.0"; SRC="$T/x"

if [ "${1:-}" = --remove ]; then
  for g in $GAME_DIRS; do
    d="$HOME_DIR/$g"
    if [ -f "$d/mdraw.dll.orig" ]; then
      rm -f "$d/mdraw.dll"; mv "$d/mdraw.dll.orig" "$d/mdraw.dll"
    fi
    rm -f "$d/ddraw.ini"; rm -rf "$d/Shaders"
    echo "$g: GSC mdraw.dll restored"
  done
  exit 0
fi

if [ ! -f "$SRC/ddraw.dll" ]; then
  mkdir -p "$T"
  [ -f "$T/cnc-ddraw.zip" ] || curl -fL --retry 3 -sS -o "$T/cnc-ddraw.zip" "$URL"
  echo "$SHA  $T/cnc-ddraw.zip" | sha256sum -c - || { rm -f "$T/cnc-ddraw.zip"; exit 2; }
  rm -rf "$SRC"; mkdir -p "$SRC"
  if command -v unzip >/dev/null 2>&1; then
    unzip -q "$T/cnc-ddraw.zip" -d "$SRC"
  else
    python3 -m zipfile -e "$T/cnc-ddraw.zip" "$SRC"
  fi
fi
[ -f "$SRC/ddraw.dll" ] || { echo "missing $SRC/ddraw.dll"; exit 2; }
for g in $GAME_DIRS; do
  d="$HOME_DIR/$g"
  [ -d "$d" ] || { echo "missing $d"; exit 2; }
  if [ ! -e "$d/mdraw.dll.orig" ] && ! cmp -s "$d/mdraw.dll" "$SRC/ddraw.dll"; then
    cp "$d/mdraw.dll" "$d/mdraw.dll.orig"
  fi
  rm -f "$d/mdraw.dll" "$d/ddraw.ini"
  cp "$SRC/ddraw.dll" "$d/mdraw.dll"
  [ -f "$HOME_DIR/config/cnc-ddraw/ddraw.ini" ] && cp "$HOME_DIR/config/cnc-ddraw/ddraw.ini" "$d/ddraw.ini"
  rm -rf "$d/Shaders"; [ -d "$SRC/Shaders" ] && cp -r "$SRC/Shaders" "$d/Shaders"
  echo "$g: cnc-ddraw 7.1.0.0 installed as mdraw.dll"
done
