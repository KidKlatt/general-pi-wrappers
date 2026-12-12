#!/usr/bin/env bash
# setup.sh: set up Cossacks: The Art of War (GOG) on a Raspberry Pi 4 or 5: Hangover 11.16 with its
# WowBox64 x86 back-end, cnc-ddraw 7.1.0.0 as the game's mdraw.dll, borderless full screen.
# Hangover is unpacked inside the game home, never installed as the system Wine. Only if Hangover
# 11.16 is already the system Wine (with WowBox64) is that one used.
# Run it ON THE PI from a copy of this folder (any place), as your normal user:
#
#   scripts/pi/setup.sh --installer ~/cossacks-installer
#
#   --installer DIR   folder holding your GOG offline installer setup_cossacks_art_of_war_*.exe
#   --home DIR        where the game is set up (default ~/caow)
#   --allow-upgrades  continue even if apt wants to upgrade or remove installed packages
#                     (default: stop, so a Pi that also runs a server is not changed by surprise)
#   --no-desktop      do not install the shortcut (desktop and app menu)
#   --jobs N          accepted for the standard interface; only one tiny DLL is built
#   --check           only check this Pi and the installer, change nothing
#
# Standard wrapper interface (general-pi-wrappers README, "Setup interface"). Exit codes:
# 0 done, 1 failed (run again to resume), 2 usage error, 3 needs you (fix what it says, rerun).
set -euo pipefail

INSTALLER_DIR=""; GAME_HOME="${CAOW_HOME:-$HOME/caow}"; ALLOW_UPGRADES=0; DESKTOP=1; JOBS=3; CHECK=0
usage() { echo "$1" >&2; echo "usage: setup.sh [--installer DIR] [--home DIR] [--allow-upgrades] [--no-desktop] [--jobs N] [--check]" >&2; exit 2; }
while [ $# -gt 0 ]; do
  case "$1" in
    --installer) [ $# -ge 2 ] || usage "--installer needs a folder"; INSTALLER_DIR="$2"; shift 2 ;;
    --home) [ $# -ge 2 ] || usage "--home needs a folder"; GAME_HOME="$2"; shift 2 ;;
    --allow-upgrades) ALLOW_UPGRADES=1; shift ;;
    --no-desktop) DESKTOP=0; shift ;;
    --jobs) [ $# -ge 2 ] || usage "--jobs needs a number"; JOBS="$2"; shift 2 ;;
    --check) CHECK=1; shift ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *) usage "unknown option: $1" ;;
  esac
done
case "$JOBS" in ''|*[!0-9]*) usage "--jobs needs a number" ;; esac

SRC="$(cd "$(dirname "$0")/../.." && pwd)"
case "$GAME_HOME" in /*) ;; *) GAME_HOME="$PWD/$GAME_HOME" ;; esac
H_="$GAME_HOME"; export CAOW_HOME="$H_"
MARK="$H_/.setup"
G="$H_/game"
if [ "$CHECK" = 0 ]; then
  mkdir -p "$MARK" "$H_/logs" "$H_/downloads" "$H_/prefixes"
  LOG="$H_/logs/setup-$(date +%Y%m%d-%H%M%S).log"
  exec > >(tee -a "$LOG") 2>&1
fi

HANGOVER_VER=11.16
HANGOVER_TAR="hangover_${HANGOVER_VER}_debian13_trixie_arm64.tar"
HANGOVER_URL="https://github.com/AndreRH/hangover/releases/download/hangover-${HANGOVER_VER}/${HANGOVER_TAR}"
HANGOVER_SHA=b5493f5903ab3c05f78bf4c03b06ac0005eb26f732437748c1592fefa45e861a
INSTALLER_GLOB='setup_cossacks_art_of_war_*.exe'
INSTALLER_SHA=1bc04d8bb95cecaf3f224fa9e627edf9b357bee49056ae502bdb0924fff36427
# command:package. wlr-randr switches the display mode in play.sh; convert makes the icon; mingw
# builds tools/mixfix.
APT_CMDS=("innoextract:innoextract" "wlr-randr:wlr-randr" "convert:imagemagick" "curl:curl" "python3:python3"
          "i686-w64-mingw32-gcc:gcc-mingw-w64-i686")

STEPS=9; STEP=0
step()  { STEP=$((STEP+1)); printf '\n==> [%d/%d] %s\n' "$STEP" "$STEPS" "$*"; }
die()   { printf '\nERROR: %s\n' "$*" >&2; exit 1; }
needs() { printf '\nNEEDS YOU: %s\n' "$*" >&2; exit 3; }
sudo_() { if [ -n "${SUDO_ASKPASS:-}" ]; then sudo -A "$@"; else sudo "$@"; fi; }
done_() { [ -f "$MARK/$1.done" ]; }
mark()  { touch "$MARK/$1.done"; }
existing_dir() { local d="$1"; while [ ! -d "$d" ]; do d="$(dirname "$d")"; done; echo "$d"; }

missing_apt() {
  local item cmd pkg
  for item in "${APT_CMDS[@]}"; do
    cmd="${item%%:*}"; pkg="${item#*:}"
    command -v "$cmd" >/dev/null 2>&1 || echo "$pkg"
  done
  dpkg -s ca-certificates >/dev/null 2>&1 || echo ca-certificates
}
missing_pkgs() { local p; for p in "$@"; do dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q ' installed$' || echo "$p"; done; }
system_hangover() {
  local p
  for p in hangover-wine hangover-wowbox64; do
    case "$(dpkg-query -W -f='${Status} ${Version}' "$p" 2>/dev/null)" in *" installed $HANGOVER_VER"*) ;; *) return 1 ;; esac
  done
}

apt_sim() {
  local sim
  sim=$(apt-get -s install --no-install-recommends "$@" 2>/dev/null) || die "apt-get -s install $* failed"
  if echo "$sim" | grep -qE '^(Remv|Inst [^ ]+ \[)'; then
    echo "$sim" | grep -E '^(Remv|Inst [^ ]+ \[)'
    [ "$ALLOW_UPGRADES" = 1 ] || needs "apt would upgrade or remove the packages above. Check them, then rerun with --allow-upgrades if that is fine."
  fi
}
apt_install() { sudo_ apt-get update -qq || true; apt_sim "$@"; sudo_ apt-get install -y --no-install-recommends "$@"; }

hash_installer() {
  if [ "$(sha256sum "$INST" | cut -d' ' -f1)" = "$INSTALLER_SHA" ]; then T=yes; else T=no
    echo "NOTE: this installer is not the tested GOG build 2.1.0.13 (SHA-256 differs); continuing."
  fi
  [ "$CHECK" = 1 ] || printf '%s %s\n' "$(basename "$INST")" "$T" > "$MARK/installer.txt"
  echo "installer: $INST (tested build: $T)"
}

write_installed() {
  python3 -I - "$H_/game.json" "$MARK/installer.txt" "$MARK/installed.json" "$H_" <<'PY'
import datetime, json, os, sys
g = json.load(open(sys.argv[1]))
name, tested = (open(sys.argv[2]).read().split() + ["", "unknown"])[:2] if os.path.exists(sys.argv[2]) else ("", "unknown")
json.dump({"slug": g["slug"], "short_id": g["short_id"], "wrapper_version": g["wrapper"]["version"],
           "home": sys.argv[4], "installer": name, "installer_tested": tested,
           "installed": datetime.datetime.now().isoformat(timespec="seconds")},
          open(sys.argv[3], "w"), indent=2)
PY
  echo "recorded: $MARK/installed.json"
}

# The largest frame of the game's own GOG icon.
make_icon() {
  local ico frame
  ico=$(ls "$G"/goggame-*.ico 2>/dev/null | head -1) || true
  [ -n "$ico" ] && command -v convert >/dev/null 2>&1 || return 1
  frame=$(identify -format '%p %w\n' "$ico" 2>/dev/null | sort -k2 -n | tail -1 | cut -d' ' -f1)
  convert "$ico[${frame:-0}]" "$H_/icon.png" 2>/dev/null && [ -s "$H_/icon.png" ]
}

install_shortcuts() {
  [ "$DESKTOP" = 1 ] || { echo "skipped (--no-desktop)"; return 0; }
  local icon_line="Icon=applications-games"
  if [ -s "$H_/icon.png" ] || make_icon; then icon_line="Icon=$H_/icon.png"; fi
  local t f targets=("$HOME/.local/share/applications")
  [ -d "$HOME/Desktop" ] && targets+=("$HOME/Desktop")
  for t in "${targets[@]}"; do
    mkdir -p "$t"
    for f in "$H_"/config/desktop/*.desktop; do
      sed -e "s#@GAME_HOME@#$H_#g" -e "s#^Icon=.*#$icon_line#" "$f" > "$t/$(basename "$f")"
      chmod +x "$t/$(basename "$f")"
    done
  done
  echo "shortcuts in: ${targets[*]}"
}

step "Checks"
[ "$(uname -m)" = aarch64 ] || needs "needs 64-bit Raspberry Pi OS (aarch64); this is $(uname -m)."
. /etc/os-release
[ "${VERSION_CODENAME:-}" = trixie ] || needs "needs Raspberry Pi OS / Debian 13 'trixie' (Hangover's package is built for it); this is ${PRETTY_NAME:-unknown}."
[ "$(getconf PAGESIZE)" = 4096 ] || needs "the kernel uses $(getconf PAGESIZE)-byte pages; Hangover needs 4 KB pages. On a Pi 5 add the line
  kernel=kernel8.img
to /boot/firmware/config.txt and reboot, then run this script again."
INST=""
if [ -n "$INSTALLER_DIR" ]; then
  [ -d "$INSTALLER_DIR" ] || needs "no such folder: $INSTALLER_DIR"
  INSTALLER_DIR="$(cd "$INSTALLER_DIR" && pwd)"
  INST=$(find "$INSTALLER_DIR" -maxdepth 1 -type f -iname "$INSTALLER_GLOB" 2>/dev/null | sort | tail -1 || true)
fi
if ! done_ unpack && [ ! -f "$G/dmcr.exe" ]; then
  [ -n "$INSTALLER_DIR" ] || needs "give the folder with your GOG installer setup_cossacks_art_of_war_*.exe: --installer DIR"
  [ -n "$INST" ] || needs "no setup_cossacks_art_of_war_*.exe in $INSTALLER_DIR"
  FREE=$(df -Pk "$(existing_dir "$H_")" | awk 'NR==2{print $4}')
  [ "$FREE" -gt 7000000 ] || needs "needs about 7 GB free in $H_ (Hangover 2.4 GB, Wine prefix 2.3 GB, game 0.4 GB, and room to unpack)"
fi
echo "game home: $H_"
if [ "$CHECK" = 1 ]; then
  need=($(missing_apt))
  [ ${#need[@]} -eq 0 ] || { echo "apt will install: ${need[*]}"; apt_sim "${need[@]}"; }
  if [ -x "$H_/hangover/usr/bin/wine" ]; then echo "Hangover: the copy in $H_/hangover is used."
  elif system_hangover; then echo "Hangover: the installed system Wine is Hangover $HANGOVER_VER and is used."
  else echo "Hangover $HANGOVER_VER will be downloaded and unpacked into $H_/hangover (system Wine untouched)."; fi
  [ -z "$INST" ] || hash_installer
  printf '\nREADY: this Pi can run the setup.\n'; exit 0
fi

step "Scripts and config into $H_"
if [ "$SRC" != "$H_" ]; then
  mkdir -p "$H_/scripts/pi" "$H_/config" "$H_/tools/mixfix"
  cp -f "$SRC"/scripts/pi/*.sh "$H_/scripts/pi/"
  cp -rf "$SRC"/config/. "$H_/config/"
  cp -f "$SRC"/tools/mixfix/mixfix.* "$H_/tools/mixfix/"
  cp -f "$SRC/game.json" "$H_/game.json"
  [ -f "$SRC/THIRD-PARTY-NOTICES.md" ] && cp -f "$SRC/THIRD-PARTY-NOTICES.md" "$H_/THIRD-PARTY-NOTICES.md"
fi
chmod +x "$H_"/scripts/pi/*.sh
echo "done"

step "Packages"
# Every time: a newer copy of this wrapper may need a package the first one did not.
need=($(missing_apt))
if [ ${#need[@]} -gt 0 ]; then
  sudo_ true || needs "needs sudo to install missing packages: ${need[*]}"
  apt_install "${need[@]}"
else
  echo "required tools are already installed."
fi

step "Hangover $HANGOVER_VER (official release) into $H_/hangover"
if [ -x "$H_/hangover/usr/bin/wine" ]; then
  echo "already unpacked: kept."
elif system_hangover; then
  echo "the system Wine is Hangover $HANGOVER_VER with WowBox64: used as it is."
else
  cd "$H_/downloads"
  if [ ! -f "$HANGOVER_TAR" ]; then
    curl -fL --retry 3 -sS -o "$HANGOVER_TAR.part" "$HANGOVER_URL" || die "download failed: $HANGOVER_URL"
    mv -f "$HANGOVER_TAR.part" "$HANGOVER_TAR"
  fi
  echo "$HANGOVER_SHA  $HANGOVER_TAR" | sha256sum -c - || die "Hangover checksum mismatch; delete $H_/downloads/$HANGOVER_TAR and retry."
  D="$H_/downloads/hangover-$HANGOVER_VER"
  rm -rf "$D"; mkdir -p "$D"; tar -xf "$HANGOVER_TAR" -C "$D"
  DEBS=("$D/hangover-wine_${HANGOVER_VER}~trixie_arm64.deb" "$D/hangover-wowbox64_${HANGOVER_VER}_arm64.deb")
  for d in "${DEBS[@]}"; do [ -f "$d" ] || die "missing in the Hangover release: $(basename "$d")"; done
  # From apt come only the libraries Hangover's Wine links against (first choice of each
  # alternative, version limits dropped); libraries already present are left alone.
  libs=($(missing_pkgs $(dpkg-deb -f "${DEBS[0]}" Depends | tr ',' '\n' |
          sed 's/|.*//; s/(.*)//; s/ //g' | grep -v -e '^hangover-' -e '^$')))
  if [ ${#libs[@]} -gt 0 ]; then
    sudo_ true || needs "needs sudo to install Hangover's libraries: ${libs[*]}"
    apt_install "${libs[@]}"
  else echo "Hangover's libraries are already installed."; fi
  rm -rf "$H_/hangover.partial"
  for d in "${DEBS[@]}"; do dpkg-deb -x "$d" "$H_/hangover.partial"; done
  rm -rf "$H_/hangover"; mv "$H_/hangover.partial" "$H_/hangover"
  rm -rf "$D" "$H_/downloads/$HANGOVER_TAR"
  "$H_/hangover/usr/bin/wine" --version
fi

step "Unpack the game from the GOG installer"
if [ -f "$G/dmcr.exe" ]; then
  echo "existing game folder kept (saves and settings stay)."
  [ -z "$INST" ] || hash_installer
  mark unpack
elif ! done_ unpack; then
  hash_installer
  rm -rf "$H_/game.x"
  innoextract --gog -s -d "$H_/game.x" "$INST" || die "innoextract failed on $INST"
  [ -f "$H_/game.x/app/dmcr.exe" ] || die "dmcr.exe missing after unpacking $INST"
  rm -rf "$G" "$G.pristine"
  mv "$H_/game.x/app" "$G"
  rm -rf "$H_/game.x"
  # A hard-linked clean copy: play.sh and cnc-ddraw replace files, never write through a link.
  cp -al "$G" "$G.pristine"
  mark unpack
else
  echo "already done"
fi

step "Wine prefix"
set -a; . "$H_/config/pi4-caow.env"; . "$H_/config/track-hangover.env"; . "$H_/config/profile-play.env"; set +a
export DISPLAY="${DISPLAY:-${DISPLAY_NUM:-:0}}" XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export WINEPREFIX WINEARCH HODLL WINEDEBUG=-all
if [ -f "$WINEPREFIX/system.reg" ]; then
  echo "existing Wine prefix kept."
  mark prefix
elif ! done_ prefix; then
  # Without this override Wine waits on an invisible "install Mono/Gecko?" question.
  WINEDLLOVERRIDES="mscoree=;mshtml=" timeout 300 $WINE_CMD wineboot -i </dev/null >/dev/null 2>&1 || true
  $WINESERVER_CMD -w </dev/null >/dev/null 2>&1 || true
  [ -f "$WINEPREFIX/system.reg" ] || die "wineboot did not create $WINEPREFIX"
  $WINESERVER_CMD -k </dev/null >/dev/null 2>&1 || true
  mark prefix
else
  echo "already done"
fi

step "DirectDraw wrapper (cnc-ddraw 7.1.0.0 as mdraw.dll)"
# Every time, so an update of this wrapper also brings its ddraw.ini.
"$H_/scripts/pi/install-cnc-ddraw.sh" || die "cnc-ddraw install failed"

step "Music volume fix (tools/mixfix as minmm.dll)"
"$H_/scripts/pi/install-mixfix.sh" || die "mixfix build or install failed"

step "Desktop shortcut and record"
install_shortcuts
write_installed

printf '\n==> Done\n'
echo "Start the game with the 'Cossacks: The Art of War' shortcut or: $H_/scripts/pi/play.sh"
