#!/usr/bin/env bash
# play.sh [--res auto|native|WxH] [--no-sound] [--fps]: start Cossacks: The Art of War (Hangover + WowBox64,
# cnc-ddraw borderless full screen). Used by the desktop shortcut. Needs no sudo.
#   --res auto   (default) run the game, and the display while it runs, at the largest mode with the
#                screen's own shape that this board is fast enough for: up to 1920 wide on a Pi 5
#                (1920x1080; 1680x1050 on a 2240x1400 screen), 1280 wide on a Pi 4 (1280x720,
#                1280x800, 1280x960, 1280x1024). The monitor scales it to the whole screen. The
#                game draws through emulated x86 code, so its cost grows with the picture size:
#                the biggest battle ran 28-29 real FPS at 1920x1080 on a Pi 5, and on a Pi 4 24 at
#                1280x800 and 11 at 2240x1400. The display mode is restored when the game ends.
#   --res WxH    the same with another size, e.g. 1280x720, 1440x900, 1680x1050, 1920x1080. If the
#                screen does not offer WxH, the display is left alone and cnc-ddraw scales the game
#                to the whole screen.
#   --res native leave the display mode alone; the game runs at the largest of its resolutions
#                that fits the screen and cnc-ddraw scales it.
#   --no-sound   start without any sound or music.
#   --fps        show Mesa's GALLIUM_HUD=fps counter (it counts presents, not game frames).
# The resolution chosen here replaces the one picked in the game's Options menu on each start.
set -u
export CAOW_HOME="${CAOW_HOME:-$(cd "$(dirname "$0")/../.." && pwd)}"
cd "$CAOW_HOME" || exit 2

RES=auto; FPS=0; SOUND=1
while [ $# -gt 0 ]; do
  case "$1" in
    --res) RES=${2:-}; shift ;;
    --res=*) RES=${1#--res=} ;;
    --no-sound) SOUND=0 ;;
    --fps) FPS=1 ;;
    -h|--help) sed -n '2,18p' "$0"; exit 0 ;;
    *) echo "usage: play.sh [--res auto|native|WxH] [--no-sound] [--fps]" >&2; exit 2 ;;
  esac
  shift
done
case "$RES" in auto|native|[0-9]*x[0-9]*) ;; *) echo "bad --res: $RES" >&2; exit 2 ;; esac

set -a
# shellcheck disable=SC1091
. "$CAOW_HOME/config/pi4-caow.env"
# shellcheck disable=SC1091
. "$CAOW_HOME/config/track-hangover.env"
# shellcheck disable=SC1091
. "$CAOW_HOME/config/profile-play.env"
set +a
[ -f "$GAME_DIR/$GAME_EXE" ] || { echo "not set up: no $CAOW_HOME/$GAME_DIR/$GAME_EXE (run scripts/pi/setup.sh)" >&2; exit 2; }

export DISPLAY="${DISPLAY:-${DISPLAY_NUM:-:0}}"
[ -n "${XAUTH:-}" ] && export XAUTHORITY="$XAUTH"
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-0}"
export WINEPREFIX WINEDEBUG="${WINEDEBUG:-fixme-all}"
if [ "$FPS" = 1 ]; then export GALLIUM_HUD=fps; else unset GALLIUM_HUD; fi

mkdir -p "$CAOW_HOME/logs"
LOG="$CAOW_HOME/logs/play-caow-$(date +%Y%m%d-%H%M%S).log"

started() {
  local p
  for p in $(pgrep -x dmcr.exe 2>/dev/null); do
    tr '\0' '\n' <"/proc/$p/environ" 2>/dev/null | grep -qxF "WINEPREFIX=$WINEPREFIX" && return 0
  done
  return 1
}
# The lock also covers the seconds after the game ends, while the display mode is put back.
exec 9>"$CAOW_HOME/.play.lock"
if ! flock -w 15 9 || started; then echo "Cossacks: The Art of War is already running." | tee -a "$LOG"; exit 1; fi

# Sound on or off: an empty Audio driver in this game's own Wine prefix means no sound device.
if grep -q '^"Audio"=""' "$WINEPREFIX/user.reg" 2>/dev/null; then HAVE=0; else HAVE=1; fi
if [ "$SOUND" != "$HAVE" ]; then
  if [ "$SOUND" = 0 ]; then set -- add 'HKCU\Software\Wine\Drivers' /v Audio /t REG_SZ /d '' /f
  else set -- delete 'HKCU\Software\Wine\Drivers' /v Audio /f; fi
  $WINE_CMD reg "$@" </dev/null >>"$LOG" 2>&1 9>&- || echo "could not change the sound setting" | tee -a "$LOG"
  $WINESERVER_CMD -w </dev/null >>"$LOG" 2>&1 9>&- || true
fi

# Resolutions the game offers (Options > Video Resolution with cnc-ddraw resolutions=2).
GAME_MODES="800x600 864x486 928x580 960x600 1024x576 1024x768 1152x720 1152x864 1280x720
1280x800 1280x960 1280x1024 1368x768 1400x1050 1440x900 1440x1080 1600x900 1680x1050 1920x1080
1024x600 960x540 1360x768 1280x540 1720x720"
game_has() { printf '%s\n' $GAME_MODES | grep -qxF "$1"; }

# Display: first enabled wlroots output (labwc). Without wlr-randr nothing is switched.
OUT=""; CUR=""; OUT_MODES=""; OUT_RATES=""
if command -v wlr-randr >/dev/null 2>&1 && wlr-randr >/tmp/caow-randr.$$ 2>/dev/null; then
  OUT=$(awk '/^[^ ]/ {name=$1} /Enabled: yes/ {print name; exit}' /tmp/caow-randr.$$)
  if [ -n "$OUT" ]; then
    eval "$(awk -v o="$OUT" '
      /^[^ ]/ {in_o=($1==o); next}
      in_o && /^    [0-9]+x[0-9]+ px/ {m=$1; r=$3; sub(",","",r); modes=modes" "m; rates=rates" "m"@"r; if ($0 ~ /current/) cur=m"@"r}
      END {print "CUR=" cur; print "OUT_MODES=\"" modes "\""; print "OUT_RATES=\"" rates "\""}' /tmp/caow-randr.$$)"
  fi
fi
rm -f /tmp/caow-randr.$$
out_has() { printf '%s\n' $OUT_MODES | grep -qxF "$1"; }
CW=${CUR%%x*}; CH=${CUR#*x}; CH=${CH%%@*}

WANT=""
if [ "$RES" = auto ] && [ -n "$CUR" ]; then
  case "$(tr -d '\0' </proc/device-tree/model 2>/dev/null)" in
    *"Raspberry Pi 5"*|*"Compute Module 5"*) MAXW=1920 ;;
    *) MAXW=1280 ;;
  esac
  # The largest mode both the screen and the game offer, with the screen's own shape (within 1 %).
  best=0
  for m in $GAME_MODES; do
    w=${m%x*}; h=${m#*x}; d=$((w * CH - h * CW)); d=${d#-}
    if [ "$w" -le "$MAXW" ] && [ "$w" -le "$CW" ] && [ $((d * 100)) -le $((h * CW)) ] && \
       [ $((w * h)) -gt "$best" ] && out_has "$m"; then WANT=$m; best=$((w * h)); fi
  done
elif [ "$RES" != auto ] && [ "$RES" != native ]; then
  WANT=$RES
fi

SWITCH=""
if [ -n "$WANT" ] && [ -n "$OUT" ] && out_has "$WANT" && [ "${CUR%@*}" != "$WANT" ]; then SWITCH=$WANT; fi
if [ -n "$WANT" ] && game_has "$WANT"; then GAME_RES=$WANT
else
  # native / no fit: the largest game resolution that fits the screen (in its new mode).
  if [ -n "$SWITCH" ]; then CW=${SWITCH%x*}; CH=${SWITCH#*x}; fi
  GAME_RES=""; best=0
  for m in $GAME_MODES; do
    w=${m%x*}; h=${m#*x}
    if [ -n "$CUR" ] && [ "$w" -le "${CW:-0}" ] && [ "$h" -le "${CH:-0}" ] && \
       [ $((w * h)) -gt "$best" ]; then GAME_RES=$m; best=$((w * h)); fi
  done
  GAME_RES=${GAME_RES:-1024x768}
fi
echo "res=$RES output=${OUT:-none} current=${CUR:-?} switch=${SWITCH:-no} game=$GAME_RES" | tee -a "$LOG"

# mode.dat holds the game resolution in its first two fields. Write a new file (it may be a hard
# link to a reference copy, which must not change).
MD="$GAME_DIR/mode.dat"
if [ -f "$MD" ]; then REST=$(cut -d' ' -f3- "$MD"); else REST="63 0 0 40 8 6 1 2"; fi
rm -f "$MD.new"; printf '%s %s %s' "${GAME_RES%x*}" "${GAME_RES#*x}" "$REST" > "$MD.new" && mv -f "$MD.new" "$MD"

restore() {
  if [ -n "$SWITCH" ]; then
    wlr-randr --output "$OUT" --mode "$CUR" >>"$LOG" 2>&1 || wlr-randr --output "$OUT" --preferred >>"$LOG" 2>&1
  fi
  $WINESERVER_CMD -k </dev/null >>"$LOG" 2>&1 || true
}
trap restore EXIT
trap 'exit 130' INT TERM HUP

if [ -n "$SWITCH" ]; then
  # The refresh rate closest to 60 Hz (all measurements ran at 60; some monitors list 75 first).
  SWITCH_RATE=$(printf '%s\n' $OUT_RATES | awk -F@ -v m="$SWITCH" '$1==m {d=$2-60; if (d<0) d=-d; if (b=="" || d<bd) {b=$0; bd=d}} END {print b}')
  wlr-randr --output "$OUT" --mode "${SWITCH_RATE:-$SWITCH}" >>"$LOG" 2>&1 || { echo "mode switch failed" >>"$LOG"; SWITCH=""; }
  sleep 2
fi

cd "$GAME_DIR" || exit 2
# WINE_CMD and GAME_ARGS are intentionally word-split.
$WINE_CMD "$GAME_EXE" ${GAME_ARGS:-} </dev/null >>"$LOG" 2>&1 9>&-
sleep 3
while started; do sleep 2; done
