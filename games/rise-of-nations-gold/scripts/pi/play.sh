#!/usr/bin/env bash
# play.sh [--expansion] [--fps]: start Rise of Nations (Hangover 11.16 + FEX, Wine's Wayland driver,
# full screen: the desktop compositor scales the game's resolution to the display).
# Used by the desktop shortcuts. Needs no sudo.
#   --expansion  start Thrones and Patriots (patriots.exe) instead of the base game (nations.exe)
#   --fps        show Mesa's frame-rate counter in the top-left corner
set -u
export RON_HOME="${RON_HOME:-$(cd "$(dirname "$0")/../.." && pwd)}"
cd "$RON_HOME" || exit 2

FPS=0; EXPANSION=0
for a in "$@"; do
  case "$a" in
    --expansion) EXPANSION=1 ;;
    --fps) FPS=1 ;;
    -h|--help) sed -n '2,6p' "$0"; exit 0 ;;
    *) echo "usage: play.sh [--expansion] [--fps]" >&2; exit 2 ;;
  esac
done

set -a
# shellcheck disable=SC1091
. "$RON_HOME/config/pi-ron.env"
# shellcheck disable=SC1091
. "$RON_HOME/config/track-hangover.env"
# shellcheck disable=SC1091
. "$RON_HOME/config/profile-play.env"
set +a
BASE_EXE="$GAME_EXE"; [ "$EXPANSION" = 1 ] && GAME_EXE="$EXPANSION_EXE"

export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-0}"
if [ "$FPS" = 1 ]; then export GALLIUM_HUD=fps; else unset GALLIUM_HUD; fi

mkdir -p "$RON_HOME/logs"
LOG="$RON_HOME/logs/play-ron-$(date +%Y%m%d-%H%M%S).log"
say() { echo "$*" | tee -a "$LOG"; }

# Both games share one Wine prefix: only one of them at a time.
started() {
  local p
  for p in $(pgrep -f "$BASE_EXE|$EXPANSION_EXE" 2>/dev/null); do
    tr '\0' '\n' <"/proc/$p/environ" 2>/dev/null | grep -qxF "WINEPREFIX=$WINEPREFIX" && return 0
  done
  return 1
}
if started; then say "Rise of Nations is already running."; exit 1; fi
[ -x "$HANGOVER_ROOT/bin/wine" ] || { say "the game's own Hangover copy is missing: $HANGOVER_ROOT (run scripts/pi/setup.sh)"; exit 2; }
[ -f "$GAME_DIR/$GAME_EXE" ] || { say "not found: $RON_HOME/$GAME_DIR/$GAME_EXE (run scripts/pi/setup.sh)"; exit 2; }

# The game exits at start when its saved resolution is not one Wine offers on this display (another
# monitor, for example). Go back to 1280x768 then.
INI="$(ls "$WINEPREFIX"/drive_c/users/*/AppData/Roaming/"Microsoft Games/Rise of Nations/rise2.ini" 2>/dev/null | head -1)"
if [ -n "$INI" ]; then
  W=$(sed -n 's/^Windowed Width=\([0-9]*\).*/\1/p' "$INI" | head -1)
  H=$(sed -n 's/^Windowed Height=\([0-9]*\).*/\1/p' "$INI" | head -1)
  OUT="$(wlr-randr 2>/dev/null | sed -nE 's/^ *([0-9]+)x([0-9]+) px.*current.*/\1 \2/p' | head -1)"
  read -r OW OH <<<"${OUT:-99999 99999}"
  # The display's current mode, and win32u's own list (dlls/win32u/sysparams.c, get_screen_sizes)
  # from 768 lines up: the game ignores anything lower. Other modes the monitor lists do not count:
  # 1366x768 is one, and the game exits with it.
  LIST="1024x768 1152x864 1280x960 1600x1200 1600x900 1920x1080 2560x1440 2880x1620 3200x1800 1440x900
1680x1050 1920x1200 2560x1600 1440x960 1920x1280 2560x1080 1920x800 3840x1600 1280x1024 1280x768 ${OW}x${OH}"
  if ! printf '%s\n' $LIST | grep -qx "${W:-0}x${H:-0}" || [ "${W:-0}" -gt "$OW" ] || [ "${H:-0}" -gt "$OH" ]; then
    say "resolution ${W:-?}x${H:-?} is not available on this display: using 1280x768."
    sed -i -E 's/^(Windowed Width)=[0-9]*/\1=1280/; s/^(Windowed Height)=[0-9]*/\1=768/' "$INI"
  fi
fi
echo "exe=$GAME_EXE fps=$FPS wine=$WINE_CMD resolution=${W:-?}x${H:-?}" >>"$LOG"

trap '$WINESERVER_CMD -k </dev/null >>"$LOG" 2>&1 || true' EXIT
cd "$GAME_DIR" || exit 2
# Without DISPLAY, winex11 fails and Wine uses winewayland.
env -u DISPLAY $WINE_CMD "$GAME_EXE" </dev/null >>"$LOG" 2>&1
$WINESERVER_CMD -w </dev/null >/dev/null 2>&1 || true
