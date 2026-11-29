#!/usr/bin/env bash
# play.sh [--fps] [--fit|--window] [--base]: start Age of Empires: Gold Edition (Hangover).
# Used by the desktop shortcut. Needs no sudo.
#   (default)  borderless full screen via cnc-ddraw OpenGL scaling: true unstretched 1280x720
#              (16:9) when UPatch HD is applied, or stretched 1024x768 when vanilla.
#   --fit      full screen using Wine's built-in ddraw + EmulateModeset=Y (4:3 side bars on
#              16:9 displays for vanilla/base; removed on exit so test harness stays intact).
#   --window   Wine virtual desktop window (Wine's built-in ddraw).
#   --base     launch the original Age of Empires 1.0b (EMPIRES.EXE) instead of Rise of Rome.
#   --fps      show Mesa's GALLIUM_HUD=fps counter in the top-left corner.
set -u
export AOEG_HOME="${AOEG_HOME:-$(cd "$(dirname "$0")/../.." && pwd)}"
cd "$AOEG_HOME" || exit 2

FPS=0; MODE=full; BASE=0
for a in "$@"; do
  case "$a" in
    --fps) FPS=1 ;;
    --fit) MODE=fit ;;
    --window) MODE=window ;;
    --base) BASE=1 ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) echo "usage: play.sh [--fps] [--fit|--window] [--base]" >&2; exit 2 ;;
  esac
done

set -a
# shellcheck disable=SC1091
. "$AOEG_HOME/config/pi4-aoeg.env"
# shellcheck disable=SC1091
. "$AOEG_HOME/config/track-hangover.env"
# shellcheck disable=SC1091
. "$AOEG_HOME/config/profile-play.env"
set +a

export DISPLAY="${DISPLAY:-${DISPLAY_NUM:-:0}}"
[ -n "${XAUTH:-}" ] && export XAUTHORITY="$XAUTH"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export WINEPREFIX WINEDEBUG="${WINEDEBUG:-fixme-all}"
if [ "$FPS" = 1 ]; then export GALLIUM_HUD=fps; else unset GALLIUM_HUD; fi

mkdir -p "$AOEG_HOME/logs"
LOG="$AOEG_HOME/logs/play-aoeg-$(date +%Y%m%d-%H%M%S).log"

started() {
  local p
  for p in $(pgrep -i '^empires' 2>/dev/null); do
    tr '\0' '\n' <"/proc/$p/environ" 2>/dev/null | grep -qxF "WINEPREFIX=$WINEPREFIX" && return 0
  done
  return 1
}
if started; then echo "Age of Empires: Gold Edition is already running." | tee -a "$LOG"; exit 1; fi

EXE_RUN="$GAME_EXE"
RUN_ARGS="${GAME_ARGS:-NOSTARTUP}"
WIN_SIZE="1024x768"
if [ "$BASE" = 1 ]; then
  EXE_RUN="EMPIRES.EXE"
  RUN_ARGS="$RUN_ARGS 1024"
elif [ -f "$GAME_DIR/up.dll" ]; then
  EXE_RUN="EMPIRESX.EXE"
  WIN_SIZE="1280x720"
  REG10='HKLM\SOFTWARE\Wow6432Node\Microsoft\Microsoft Games\Age of Empires Expansion\1.0'
  CUR_PATH=$($WINE_CMD reg query "$REG10" /v "EXE Path" </dev/null 2>/dev/null | sed -n 's/.*EXE Path[[:space:]]*REG_SZ[[:space:]]*//p' | tr -d '\r' | head -1)
  WANT_PATH=$(WINEPREFIX="$WINEPREFIX" /usr/bin/winepath -w "$AOEG_HOME/$GAME_DIR" 2>/dev/null || echo 'Z:\home\admin\aoeg\game')
  if [ "$CUR_PATH" != "$WANT_PATH" ]; then
    $WINE_CMD reg add "$REG10" /v "EXE Path" /t REG_SZ /d "$WANT_PATH" /f </dev/null >>"$LOG" 2>&1 || true
  fi
else
  EXE_RUN="EMPIRESX.EXE"
  RUN_ARGS="$RUN_ARGS 1024"
fi

if [ "$MODE" = full ] && ! grep -q cnc-ddraw "$GAME_DIR/ddraw.ini" 2>/dev/null; then
  echo "cnc-ddraw not installed in $GAME_DIR, using --fit" | tee -a "$LOG"
  MODE=fit
fi
echo "exe=$EXE_RUN args=$RUN_ARGS mode=$MODE size=$WIN_SIZE" >>"$LOG"

REGKEY='HKCU\Software\Wine\X11 Driver'
if [ "$MODE" = fit ]; then
  $WINE_CMD reg add "$REGKEY" /v EmulateModeset /t REG_SZ /d Y /f </dev/null >>"$LOG" 2>&1 || true
else
  $WINE_CMD reg delete "$REGKEY" /v EmulateModeset /f </dev/null >>"$LOG" 2>&1 || true
fi
$WINESERVER_CMD -w </dev/null >/dev/null 2>&1 || true

restore() {
  $WINE_CMD reg delete "$REGKEY" /v EmulateModeset /f </dev/null >>"$LOG" 2>&1 || true
  $WINESERVER_CMD -k </dev/null >>"$LOG" 2>&1 || true
}
trap restore EXIT

cd "$GAME_DIR" || exit 2
# RUN_ARGS and WINE_CMD are intentionally word-split.
case "$MODE" in
  full)
    WINEDLLOVERRIDES="ddraw=n,b${WINEDLLOVERRIDES:+;$WINEDLLOVERRIDES}" $WINE_CMD "$EXE_RUN" $RUN_ARGS </dev/null >>"$LOG" 2>&1 ;;
  window)
    WINEDLLOVERRIDES="ddraw=b${WINEDLLOVERRIDES:+;$WINEDLLOVERRIDES}" $WINE_CMD explorer "/desktop=AOEG,$WIN_SIZE" "$EXE_RUN" $RUN_ARGS </dev/null >>"$LOG" 2>&1 ;;
  fit)
    WINEDLLOVERRIDES="ddraw=b${WINEDLLOVERRIDES:+;$WINEDLLOVERRIDES}" $WINE_CMD "$EXE_RUN" $RUN_ARGS </dev/null >>"$LOG" 2>&1 ;;
esac

sleep 3
while started; do sleep 2; done