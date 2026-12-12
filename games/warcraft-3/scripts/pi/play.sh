#!/usr/bin/env bash
# play.sh [--fps]: start Warcraft III: Reign of Chaos (Hangover 11.16 + FEX, the game's own OpenGL
# renderer, full screen: Wine scales the game's resolution to the screen and leaves the display mode
# alone). Used by the desktop shortcut. Needs no sudo.
#   --fps   show Mesa's frame-rate counter in the top-left corner
# Exit codes: 0 played, 1 this game is already running, 2 not set up or usage error.
set -u
export WC3_HOME="${WC3_HOME:-$(cd "$(dirname "$0")/../.." && pwd)}"
cd "$WC3_HOME" || exit 2

FPS=0
for a in "$@"; do
  case "$a" in
    --fps) FPS=1 ;;
    -h|--help) sed -n '2,6p' "$0"; exit 0 ;;
    *) echo "usage: play.sh [--fps]" >&2; exit 2 ;;
  esac
done

set -a
# shellcheck disable=SC1091
. "$WC3_HOME/config/pi-wc3.env"
# shellcheck disable=SC1091
. "$WC3_HOME/config/track-hangover.env"
# shellcheck disable=SC1091
. "$WC3_HOME/config/profile-play.env"
set +a
[ -x "$WINE_CMD" ] || { echo "the game's own Hangover copy is missing: $HANGOVER_ROOT (run scripts/pi/setup.sh)" >&2; exit 2; }
[ -f "$GAME_DIR/$GAME_EXE" ] || { echo "not set up: no $WC3_HOME/$GAME_DIR/$GAME_EXE (run scripts/pi/setup.sh)" >&2; exit 2; }

export DISPLAY="${DISPLAY:-${DISPLAY_NUM:-:0}}"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export WINEDEBUG="${WINEDEBUG:-fixme-all}"
if [ "$FPS" = 1 ]; then export GALLIUM_HUD=fps; else unset GALLIUM_HUD; fi

mkdir -p "$WC3_HOME/logs"
LOG="$WC3_HOME/logs/play-wc3-$(date +%Y%m%d-%H%M%S).log"

# The process id of this home's running game (another Wine prefix does not count).
game_pid() {
  local p
  for p in $(pgrep -x "$GAME_EXE" 2>/dev/null); do
    tr '\0' '\n' <"/proc/$p/environ" 2>/dev/null | grep -qxF "WINEPREFIX=$WINEPREFIX" && { echo "$p"; return 0; }
  done
  return 1
}
exec 9>"$WC3_HOME/.play.lock"
if ! flock -n 9 || game_pid >/dev/null; then echo "Warcraft III is already running." | tee -a "$LOG"; exit 1; fi

# The game's frame-buffer lock costs several FPS on the Pi. The game switches it back on when it
# writes its video settings for the first time, so it is checked at every start.
if ! awk '/^\[/{v=index(tolower($0),"warcraft iii\\\\video]")} v && /^"lockfb"=dword:00000000/{f=1} END{exit !f}' "$WINEPREFIX/user.reg" 2>/dev/null; then
  "$WINE_CMD" reg add 'HKCU\Software\Blizzard Entertainment\Warcraft III\Video' /v lockfb /t REG_DWORD /d 0 /f </dev/null >>"$LOG" 2>&1 9>&- || true
  echo "lockfb switched off" >>"$LOG"
fi

# The picture keeps its shape, with a bar on each side. The game leaves the left one white;
# tools/sidebars paints both black. It needs the shape of the resolution set in the game's options.
read -r W H < <(awk '/^\[/{v=index(tolower($0),"warcraft iii\\\\video]")}
  v && /^"reswidth"=dword:/{split($0,a,":"); w=a[2]} v && /^"resheight"=dword:/{split($0,a,":"); h=a[2]}
  END{print (w?w:"00000004"), (h?h:"00000003")}' "$WINEPREFIX/user.reg" 2>/dev/null)
W=$((16#${W:-4})); H=$((16#${H:-3}))
[ "$W" -gt 0 ] && [ "$H" -gt 0 ] || { W=4; H=3; }
echo "fps=$FPS picture=$W:$H wine=$WINE_CMD" >>"$LOG"
if [ -x "$WC3_HOME/tools/sidebars" ]; then
  ( exec 9>&-
    for _ in $(seq 1 60); do
      P="$(game_pid)" && exec "$WC3_HOME/tools/sidebars" "$W" "$H" "$P" "$GAME_EXE"
      sleep 1
    done ) >>"$LOG" 2>&1 &
fi

trap '$WINESERVER_CMD -k </dev/null >>"$LOG" 2>&1 9>&- || true' EXIT
trap 'exit 130' INT TERM HUP
cd "$GAME_DIR" || exit 2
# In the background, so that stopping this script also closes the game at once (the traps above).
# GAME_ARGS is intentionally word-split.
"$WINE_CMD" "$GAME_EXE" ${GAME_ARGS:-} </dev/null >>"$LOG" 2>&1 9>&- &
wait $! || true
while game_pid >/dev/null; do sleep 2; done
exit 0
