#!/usr/bin/env bash
# play.sh [--fps]: play Star Wars: Battlefront full screen (Hangover 11.16 + FEX). Used by the shortcut.
#   --fps   show the frame rate (Mesa's counter)
# The display is set to the game's resolution while it runs and restored afterwards. The resolution is the
# one chosen in the game (Options, Video), which is saved in the player profile; play.sh only reads it.
# Before the first profile exists: 1280x800, or the nearest size this display offers.
# Exit codes: 0 played, 1 already running, 2 not set up or usage error.
set -u
SWBF_HOME="${SWBF_HOME:-$(cd "$(dirname "$(readlink -f "$0")")/../.." && pwd)}"; export SWBF_HOME
cd "$SWBF_HOME" || exit 2
unset GALLIUM_HUD
for a in "$@"; do
  case "$a" in
    --fps) export GALLIUM_HUD=simple,fps ;;
    -h|--help) sed -n '2,7p' "$0"; exit 0 ;;
    *) echo "usage: play.sh [--fps]" >&2; exit 2 ;;
  esac
done
set -a; . config/pi-swbf.env; . config/track-hangover.env; . config/profile-play.env; set +a
export DISPLAY="${DISPLAY:-:0}" XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" WAYLAND_DISPLAY="${WAYLAND_DISPLAY:-wayland-0}"
pgrep -x Battlefront.exe >/dev/null && { echo "Battlefront is already running."; exit 1; }
[ -x "$WINE_CMD" ] && [ -f "$GAME_DIR/$GAME_EXE" ] && [ -f "$WINEPREFIX/system.reg" ] ||
  { echo "Not set up in $SWBF_HOME: run scripts/pi/setup.sh first."; exit 2; }

OUT=$(wlr-randr | awk '/^[^ ]/{o=$1} /current/{print o; exit}')
[ -n "$OUT" ] || { echo "No Wayland desktop found; log in to the Pi's desktop first."; exit 2; }
# A virtual screen (no monitor) lists its modes without a refresh rate.
OLD=$(wlr-randr --output "$OUT" | awk '/current/{print $1 ($3+0 ? "@" $3+0 : ""); exit}')
# The mode of this size with the refresh rate nearest to 60 Hz.
mode() { wlr-randr --output "$OUT" | awk -v r="$1" '$1==r {d=$3-60; if(d<0)d=-d; if(b==""||d<bd){b=$1 ($3+0 ? "@" $3+0 : ""); bd=d}} END{print b}'; }
# Screen size in the newest player profile: two 16-bit numbers at 0x376.
SIZE=$(python3 -I - "$GAME_DIR/SaveGames" <<'PY'
import glob, os, struct, sys
p = sorted(glob.glob(os.path.join(glob.escape(sys.argv[1]), "*.profile2")), key=os.path.getmtime)
d = open(p[-1], "rb").read() if p else b""
w, h = struct.unpack_from("<HH", d, 0x376) if len(d) >= 0x37a else (0, 0)
if 640 <= w <= 7680 and 480 <= h <= 4320: print(f"{w}x{h}")
PY
)
NEW=""; [ -n "$SIZE" ] && NEW=$(mode "$SIZE")
if [ -z "$NEW" ]; then
  [ -n "$SIZE" ] && echo "This display has no $SIZE mode, the size saved in the game. Choose another one in Options, Video."
  for SIZE in 1280x800 1280x720 1360x768 1366x768 1024x768 "${OLD%@*}"; do NEW=$(mode "$SIZE"); [ -n "$NEW" ] && break; done
fi
[ -n "$NEW" ] || { SIZE=${OLD%@*}; NEW=$OLD; }
echo "playing at $NEW (desktop $OLD)"

restore() { $WINESERVER_CMD -k 2>/dev/null; [ "$NEW" = "$OLD" ] || wlr-randr --output "$OUT" --mode "$OLD"; }
trap restore EXIT; trap 'exit 130' INT TERM HUP
[ "$NEW" = "$OLD" ] || { wlr-randr --output "$OUT" --mode "$NEW"; sleep 1; }
scripts/pi/set-res.sh "${SIZE%x*}" "${SIZE#*x}"
mkdir -p logs; cd "$GAME_DIR" || exit 2
$WINE_CMD "$GAME_EXE" /lang 0 /resolution "${SIZE%x*}" "${SIZE#*x}" ${GAME_ARGS:-} >"$SWBF_HOME/logs/play.log" 2>&1
$WINESERVER_CMD -w
exit 0
