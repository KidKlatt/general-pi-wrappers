#!/usr/bin/env bash
# play.sh [--fps] [--no-overlay]: start Empire Earth Gold Edition (Hangover 11.16 + FEX, Wine's
# Wayland driver, full screen: the desktop compositor scales the game's 800x600 to the display).
# Used by the desktop shortcut. Needs no sudo.
#   --fps         show Mesa's frame-rate counter (GALLIUM_HUD=fps) in the top-left corner.
#   --no-overlay  without the GDI overlay (WINE_DDRAW_GDI_OVERLAY=0): slower with units selected
#                 (14 instead of 18 FPS in a large scenario), but without the overlay's rare
#                 freeze on unit selection (seen once). Use it if the game freezes.
set -u
export EEG_HOME="${EEG_HOME:-$(cd "$(dirname "$0")/../.." && pwd)}"
cd "$EEG_HOME" || exit 2

FPS=0; OVERLAY=1
for a in "$@"; do
  case "$a" in
    --fps) FPS=1 ;;
    --no-overlay) OVERLAY=0 ;;
    -h|--help) sed -n '2,9p' "$0"; exit 0 ;;
    *) echo "usage: play.sh [--fps] [--no-overlay]" >&2; exit 2 ;;
  esac
done

set -a
# shellcheck disable=SC1091
. "$EEG_HOME/config/pi4-eeg.env"
# shellcheck disable=SC1091
. "$EEG_HOME/config/track-hangover.env"
# shellcheck disable=SC1091
. "$EEG_HOME/config/profile-play.env"
set +a
[ "$OVERLAY" = 0 ] && export WINE_DDRAW_GDI_OVERLAY=0

export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-0}"
export WINEPREFIX WINEDEBUG="${WINEDEBUG:-fixme-all}"
if [ "$FPS" = 1 ]; then export GALLIUM_HUD=fps; else unset GALLIUM_HUD; fi

mkdir -p "$EEG_HOME/logs"
LOG="$EEG_HOME/logs/play-eeg-$(date +%Y%m%d-%H%M%S).log"

started() {
  local p
  for p in $(pgrep -f "$GAME_EXE" 2>/dev/null); do
    tr '\0' '\n' <"/proc/$p/environ" 2>/dev/null | grep -qxF "WINEPREFIX=$WINEPREFIX" && return 0
  done
  return 1
}
if started; then echo "Empire Earth is already running." | tee -a "$LOG"; exit 1; fi
[ -x "$EEG_HOME/hangover/usr/bin/wine" ] || { echo "the game's own Hangover copy is missing: $EEG_HOME/hangover (run scripts/pi/setup.sh)" | tee -a "$LOG"; exit 2; }
[ -d "$GAME_DIR" ] || { echo "game folder not found: $EEG_HOME/$GAME_DIR (run scripts/pi/setup.sh)" | tee -a "$LOG"; exit 2; }
echo "overlay=$OVERLAY fps=$FPS wine=$WINE_CMD" >>"$LOG"

trap '$WINESERVER_CMD -k </dev/null >>"$LOG" 2>&1 || true' EXIT
cd "$GAME_DIR" || exit 2
# Wine's Wayland driver: without DISPLAY, winex11 fails and Wine uses winewayland.
# WINE_CMD and GAME_ARGS are intentionally word-split.
env -u DISPLAY $WINE_CMD "$GAME_EXE" ${GAME_ARGS:-} </dev/null >>"$LOG" 2>&1
$WINESERVER_CMD -w </dev/null >/dev/null 2>&1 || true
