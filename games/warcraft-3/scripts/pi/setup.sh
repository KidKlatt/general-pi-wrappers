#!/usr/bin/env bash
# setup.sh: set up Warcraft III: Reign of Chaos on a Raspberry Pi: a private copy of Hangover 11.16
# (FEX for the 32-bit game), your disc's own installer, Blizzard's 1.27b patch, LAV Filters for the
# movies, full screen through play.sh. Guide: docs/SETUP.md.
#
# Run it ON THE PI, from a copy of this folder, with the Pi's desktop on its screen:
#
#   <this folder>/scripts/pi/setup.sh --installer ~/wc3-files
#
#   --installer DIR   folder holding the two files you supply:
#                       - an image (.iso) of your Reign of Chaos disc (volume label WARCRAFT_III)
#                       - Blizzard's patch War3ROC_127b_English.exe
#   --home DIR        where the game is set up (default ~/wc3)
#   --allow-upgrades  continue even if apt wants to upgrade or remove installed packages
#                     (default: stop, so a Pi that also runs a server is not changed by surprise)
#   --no-desktop      do not install the shortcuts (desktop and app menu)
#   --jobs N          accepted for the standard interface; nothing large is compiled here
#   --check           only check this Pi and the files, change nothing
#
# In the middle, Blizzard's installer opens on the Pi's screen and waits for you: click through it
# and type the CD key of your copy. The key is never read or written by this script.
#
# Standard wrapper interface (general-pi-wrappers README, "Setup interface"). Exit codes:
# 0 done, 1 failed (run again to resume), 2 usage error, 3 needs you (fix what it says, rerun).
# Every step leaves a marker in <home>/.setup/, so running the script again skips finished steps
# and resumes after a failure. Delete a marker to redo that step. Nothing outside the game home is
# changed except apt packages and the shortcuts; the system's Wine (if any) is not touched. It uses
# sudo only for apt.
set -euo pipefail

INSTALLER_DIR=""; GAME_HOME="${WC3_HOME:-$HOME/wc3}"; ALLOW_UPGRADES=0; DESKTOP=1; JOBS=2; CHECK=0
usage() { echo "$1" >&2; echo "usage: setup.sh [--installer DIR] [--home DIR] [--allow-upgrades] [--no-desktop] [--jobs N] [--check]" >&2; exit 2; }
while [ $# -gt 0 ]; do
  case "$1" in
    --installer) [ $# -ge 2 ] || usage "--installer needs a folder"; INSTALLER_DIR="$2"; shift 2 ;;
    --home) [ $# -ge 2 ] || usage "--home needs a folder"; GAME_HOME="$2"; shift 2 ;;
    --allow-upgrades) ALLOW_UPGRADES=1; shift ;;
    --no-desktop) DESKTOP=0; shift ;;
    --jobs) [ $# -ge 2 ] || usage "--jobs needs a number"; JOBS="$2"; shift 2 ;;
    --check) CHECK=1; shift ;;
    -h|--help) sed -n '2,28p' "$0"; exit 0 ;;
    *) usage "unknown option: $1" ;;
  esac
done
case "$JOBS" in ''|*[!0-9]*) usage "--jobs needs a number" ;; esac

REPO="$(cd "$(dirname "$0")/../.." && pwd)"
case "$GAME_HOME" in /*) ;; *) GAME_HOME="$PWD/$GAME_HOME" ;; esac
H_="$GAME_HOME"
export WC3_HOME="$H_"
MARK="$H_/.setup"
if [ "$CHECK" = 0 ]; then
  mkdir -p "$H_/logs" "$MARK" "$H_/downloads" "$H_/prefixes" "$H_/tools"
  LOG="$H_/logs/setup-$(date +%Y%m%d-%H%M%S).log"
  exec > >(tee -a "$LOG") 2>&1
fi

# Pinned versions: what the working Pis use.
HANGOVER_VER=11.16
HANGOVER_TAR="hangover_${HANGOVER_VER}_debian13_trixie_arm64.tar"
HANGOVER_URL="https://github.com/AndreRH/hangover/releases/download/hangover-${HANGOVER_VER}/${HANGOVER_TAR}"
HANGOVER_SHA=b5493f5903ab3c05f78bf4c03b06ac0005eb26f732437748c1592fefa45e861a
# The splitter and decoders for the game's movies (Wine's own crash this game).
LAV_EXE=LAVFilters-0.74.1-Installer.exe
LAV_URL="https://github.com/Nevcairiel/LAVFilters/releases/download/0.74.1/${LAV_EXE}"
LAV_SHA=181e24428eaa34d0121cd53ec829c18e52d028689e12a7326f952989daa44ddb
# The user's files the project was tested with; others only give a note.
ISO_LABEL=WARCRAFT_III
ISO_SHA=c2165fd3ff22e76127c13baff845570b52f6481def519784335b844a9e240057
PATCH_SHA=a431888d27317560c9c8a96821b74e9fc2d6a696c4108fa0c9fcce5b99636c9c
# libc6-dev is listed by name: apt installs without recommended packages here, and gcc only
# recommends it. imagemagick makes the shortcut's icon from the disc's.
APT_PKGS=(7zip curl ca-certificates python3 procps imagemagick gcc libc6-dev libx11-dev)

STEPS=10; STEP=0
step()  { STEP=$((STEP+1)); printf '\n==> [%d/%d] %s\n' "$STEP" "$STEPS" "$*"; }
die()   { printf '\nERROR: %s\n' "$*" >&2; exit 1; }
needs() { printf '\nNEEDS YOU: %s\n' "$*" >&2; exit 3; }
# sudo with a graphical password box when a tool provides one (SUDO_ASKPASS, README "Setup interface").
sudo_() { if [ -n "${SUDO_ASKPASS:-}" ]; then sudo -A "$@"; else sudo "$@"; fi; }
missing_pkgs() { local p; for p in "$@"; do dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q ' installed$' || echo "$p"; done; }
done_() { [ -f "$MARK/$1.done" ]; }
mark()  { touch "$MARK/$1.done"; }
existing_dir() { local d="$1"; while [ ! -d "$d" ]; do d="$(dirname "$d")"; done; echo "$d"; }

# apt install with a simulation first: stop if it would upgrade or remove anything.
apt_sim() {
  local sim
  sim="$(apt-get -s install --no-install-recommends "$@" 2>/dev/null)" || die "apt simulation failed for: $*"
  if printf '%s\n' "$sim" | grep -Eq '^(Remv |Inst [^ ]+ \[)'; then
    printf '%s\n' "$sim" | grep -E '^(Remv |Inst [^ ]+ \[)'
    if [ "$ALLOW_UPGRADES" != 1 ]; then
      needs "apt would upgrade or remove the packages above. Nothing was installed. Check them, then rerun with --allow-upgrades if that is fine on this Pi."
    fi
  fi
  echo "new packages: $(printf '%s\n' "$sim" | grep -c '^Inst ' || true)"
}
apt_install() { apt_sim "$@"; sudo_ apt-get install -y --no-install-recommends "$@"; }

# download <url> <file in downloads> <sha256>
download() {
  cd "$H_/downloads"
  if [ ! -f "$2" ]; then
    curl -fL --retry 3 -o "$2.partial" "$1" || die "download failed: $1"
    mv "$2.partial" "$2"
  fi
  echo "$3  $2" | sha256sum -c - || die "checksum mismatch for $2; delete $H_/downloads/$2 and retry."
}

# The two files the user supplies, in the installer folder or one level below. The disc is
# recognised by its volume label, the patch by its name.
find_installer() {
  local f l miss=()
  ISO=""; PATCH=""
  [ -d "$INSTALLER_DIR" ] || needs "no such folder: $INSTALLER_DIR"
  while IFS= read -r -d '' f; do
    case "${f,,}" in
      *.iso) l="$(dd if="$f" bs=1 skip=32808 count=32 2>/dev/null | tr -d '\0 ')"
             [ "$l" = "$ISO_LABEL" ] && ISO="$f" ;;
      */war3roc_127b_*.exe) PATCH="$f" ;;
    esac
  done < <(find -L "$INSTALLER_DIR" -maxdepth 2 -type f \( -iname '*.iso' -o -iname '*.exe' \) -print0)
  [ -n "$ISO" ] || miss+=("an image (.iso) of your Reign of Chaos disc (volume label $ISO_LABEL)")
  [ -n "$PATCH" ] || miss+=("Blizzard's patch War3ROC_127b_English.exe")
  [ ${#miss[@]} -eq 0 ] || needs "missing in $INSTALLER_DIR:
$(printf '  - %s\n' "${miss[@]}")
You supply these yourself; the patch is required (docs/SETUP.md says why)."
}
hash_installer() {
  ISO_TESTED=yes; local t=yes
  echo "Checking your files..."
  [ "$(sha256sum "$ISO" | cut -d' ' -f1)" = "$ISO_SHA" ] || { ISO_TESTED=no; t=no; echo "NOTE: $(basename "$ISO") is not the disc image the project was tested with. Continuing anyway."; }
  [ "$(sha256sum "$PATCH" | cut -d' ' -f1)" = "$PATCH_SHA" ] || { t=no; echo "NOTE: $(basename "$PATCH") is not the patch file the project was tested with. Its language must match your disc. Continuing anyway."; }
  echo "disc image: $ISO"
  echo "patch: $PATCH"
  [ "$CHECK" = 1 ] || printf '%s\n%s\n' "$t" "$(basename "$ISO"), $(basename "$PATCH")" > "$MARK/installer.txt"
}

write_installed() {
  python3 -I - "$H_/game.json" "$MARK/installer.txt" "$MARK/installed.json" "$H_" <<'PY'
import datetime, json, os, sys
g = json.load(open(sys.argv[1]))
tested, name = open(sys.argv[2]).read().splitlines()[:2] if os.path.exists(sys.argv[2]) else ("unknown", "")
json.dump({"slug": g["slug"], "short_id": g["short_id"], "wrapper_version": g["wrapper"]["version"],
           "home": sys.argv[4], "installer": name, "installer_tested": tested,
           "installed": datetime.datetime.now().isoformat(timespec="seconds")},
          open(sys.argv[3], "w"), indent=2)
PY
  echo "recorded: $MARK/installed.json"
}

# The largest frame of the disc's own icon.
make_icon() {
  local ico="$H_/disc/War3.ico" frame
  [ -f "$ico" ] || return 1
  frame="$(identify -format '%w %s\n' "$ico" 2>/dev/null | sort -n | tail -1 | cut -d' ' -f2)"
  convert "$ico[${frame:-0}]" "$H_/icon.png" 2>/dev/null && [ -s "$H_/icon.png" ]
}
install_shortcuts() {
  [ "$DESKTOP" = 1 ] || { echo "skipped (--no-desktop)"; return 0; }
  local t f icon_line="Icon=applications-games" targets=("$HOME/.local/share/applications")
  if [ -s "$H_/icon.png" ] || make_icon; then icon_line="Icon=$H_/icon.png"; fi
  [ -d "$HOME/Desktop" ] && targets+=("$HOME/Desktop")
  for t in "${targets[@]}"; do
    mkdir -p "$t"
    for f in "$H_"/config/desktop/*.desktop; do
      sed -e "s#@GAME_HOME@#$H_#g" -e "s#^Icon=.*#$icon_line#" "$f" > "$t/.$(basename "$f").new"
      chmod +x "$t/.$(basename "$f").new"; mv -f "$t/.$(basename "$f").new" "$t/$(basename "$f")"
    done
  done
  echo "shortcuts in: ${targets[*]}"
}

# Is anything of this game home running? Every Wine process carries WINEPREFIX in its environment.
prefix_busy() {
  local p
  for p in /proc/[0-9]*; do
    { tr '\0' '\n' < "$p/environ"; } 2>/dev/null | grep -qxF "WINEPREFIX=$H_/prefixes/hangover" && return 0
  done
  return 1
}

# The disc's 1.00 game file carries copy protection (sections .cms_t/.cms_d) that does not run here;
# 1.27b has none.
is_patched() { [ -f "$1/war3.exe" ] && ! grep -aq '\.cms_t' "$1/war3.exe"; }

# ---------------------------------------------------------------------------------------------
step "Checking this Pi"
[ "$(uname -m)" = aarch64 ] || needs "needs a 64-bit (aarch64) OS; this is $(uname -m)."
. /etc/os-release
[ "${VERSION_CODENAME:-}" = trixie ] || needs "needs Debian 13 'trixie' / Raspberry Pi OS based on it (Hangover's package is built for trixie); this is ${PRETTY_NAME:-unknown}."
PAGE="$(getconf PAGESIZE)"
if [ "$PAGE" != 4096 ]; then
  needs "the kernel uses ${PAGE}-byte pages; Hangover needs 4 KB pages. On a Pi 5 add the line
  kernel=kernel8.img
to /boot/firmware/config.txt and reboot, then run this script again."
fi
FREE_GB=$(( $(df -Pk "$(existing_dir "$H_")" | awk 'NR==2{print $4}') / 1024 / 1024 ))
[ "$FREE_GB" -ge 8 ] || done_ install || needs "needs about 8 GB free for $H_; only ${FREE_GB} GB free."
export DISPLAY="${DISPLAY:-:0}" XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
d="${DISPLAY#*:}"; [ -S "/tmp/.X11-unix/X${d%%.*}" ] ||
  needs "no desktop found on display $DISPLAY. Blizzard's installer needs the Pi's desktop: start it, then run this script again."
[ "$CHECK" = 1 ] || sudo_ true || needs "needs sudo for apt."
! prefix_busy || needs "Warcraft III or its installer is running from $H_. Close it, wait a few seconds and run this script again."
echo "OK: $(tr -d '\0' </proc/device-tree/model 2>/dev/null), ${PRETTY_NAME}, ${FREE_GB} GB free, into $H_"

HAVE_GAME=0; is_patched "$H_/game" && HAVE_GAME=1
NEED_FILES=0; { done_ patch || [ "$HAVE_GAME" = 1 ]; } || NEED_FILES=1
if [ "$NEED_FILES" = 1 ]; then
  [ -n "$INSTALLER_DIR" ] || needs "give the folder with your disc image and Blizzard's 1.27b patch: --installer DIR"
  find_installer
fi
if [ "$CHECK" = 1 ]; then
  if ! done_ apt; then
    need=($(missing_pkgs "${APT_PKGS[@]}"))
    if [ ${#need[@]} -gt 0 ]; then echo "apt will install: ${need[*]}"; apt_sim "${need[@]}"; fi
  fi
  if [ "$NEED_FILES" = 1 ]; then
    hash_installer
    done_ install || echo "During the setup Blizzard's installer opens on the Pi's screen; have your CD key at hand."
  fi
  printf '\nREADY: this Pi can run the setup.\n'; exit 0
fi
[ "$NEED_FILES" = 0 ] || hash_installer

# Set up earlier without markers: keep what is already there (saves are in game/).
if [ "$HAVE_GAME" = 1 ] && ! done_ patch; then
  echo "patched game already present: kept (saves stay)."
  for m in install patch; do mark $m; done
fi
if ! done_ prefix && [ -f "$H_/prefixes/hangover/system.reg" ]; then
  echo "Wine prefix already present: kept."; mark prefix
fi
if ! done_ hangover && [ -f "$H_/hangover/usr/lib/wine/aarch64-windows/libwow64fex.dll" ] &&
   [ "$("$H_/hangover/usr/bin/wine" --version 2>/dev/null)" = "wine-$HANGOVER_VER" ]; then
  echo "Hangover $HANGOVER_VER already present: kept."; mark hangover
fi

# ---------------------------------------------------------------------------------------------
step "Copying the project's scripts and config to $H_"
if [ "$REPO" != "$H_" ]; then
  for d in scripts config tools docs; do
    [ -d "$REPO/$d" ] || die "$REPO/$d is missing; run the script from a full copy of the project."
    mkdir -p "$H_/$d"
    cp -r "$REPO/$d/." "$H_/$d/"
  done
  cp -f "$REPO/game.json" "$H_/game.json"
  chmod +x "$H_"/scripts/pi/*.sh
fi
echo "OK"

# ---------------------------------------------------------------------------------------------
step "Installing helper packages (apt, simulated first)"
if ! done_ apt; then
  need=($(missing_pkgs "${APT_PKGS[@]}"))
  if [ ${#need[@]} -eq 0 ]; then
    echo "all helper packages are installed."
  else
    sudo_ apt-get update
    apt_install "${need[@]}"
  fi
  mark apt
else echo "already done"; fi

# ---------------------------------------------------------------------------------------------
step "Unpacking Hangover $HANGOVER_VER (official release) into $H_/hangover"
if ! done_ hangover; then
  download "$HANGOVER_URL" "$HANGOVER_TAR" "$HANGOVER_SHA"
  D="$H_/downloads/hangover-$HANGOVER_VER"
  rm -rf "$D" && mkdir -p "$D" && tar -xf "$HANGOVER_TAR" -C "$D"
  # FEX for the 32-bit game, and for the 64-bit half of the LAV Filters installer.
  DEBS=("$D/hangover-wine_${HANGOVER_VER}~trixie_arm64.deb" "$D/hangover-libwow64fex_${HANGOVER_VER}_arm64.deb"
        "$D/hangover-libarm64ecfex_${HANGOVER_VER}_arm64.deb")
  for d in "${DEBS[@]}"; do [ -f "$d" ] || die "missing in the Hangover release: $(basename "$d")"; done
  # Only the libraries Hangover's Wine links against come from apt (first choice of each
  # alternative, version limits dropped); libraries already present are left alone. Wine itself is
  # unpacked under the game home and never installed as the system Wine.
  libs=()
  for p in $(dpkg-deb -f "${DEBS[0]}" Depends | tr ',' '\n' |
             sed 's/|.*//; s/(.*)//; s/ //g' | grep -v -e '^hangover-' -e '^$'); do
    dpkg-query -W -f='${Status}' "$p" 2>/dev/null | grep -q ' installed$' || libs+=("$p")
  done
  if [ ${#libs[@]} -gt 0 ]; then apt_install "${libs[@]}"; else echo "Hangover's libraries are already installed."; fi
  rm -rf "$H_/hangover.partial"
  for d in "${DEBS[@]}"; do dpkg-deb -x "$d" "$H_/hangover.partial"; done
  rm -rf "$H_/hangover" && mv "$H_/hangover.partial" "$H_/hangover"
  "$H_/hangover/usr/bin/wine" --version
  cd "$H_"; rm -rf "$D"; rm -f "$H_/downloads/$HANGOVER_TAR"
  mark hangover
else echo "already done"; fi

# ---------------------------------------------------------------------------------------------
step "Creating the Wine prefix"
set -a
. "$H_/config/pi-wc3.env"
. "$H_/config/track-hangover.env"
set +a
# No Mono/Gecko questions (they would wait unseen), no menu entries from Windows installers, and no
# winegstreamer (it crashes this game).
export WINEDEBUG=fixme-all WINEDLLOVERRIDES="mscoree=;mshtml=;winemenubuilder.exe=d;winegstreamer="
wine_()   { "$WINE_CMD" "$@" </dev/null; }
wait_()   { "$WINESERVER_CMD" -w </dev/null || true; }
stop_()   { "$WINESERVER_CMD" -k </dev/null 2>/dev/null || true; wait_; }
# Nothing of the prefix is left behind when the script ends or is stopped.
trap stop_ EXIT
trap 'exit 130' INT TERM HUP
C="$WINEPREFIX/drive_c"
if ! done_ prefix; then
  rm -rf "$WINEPREFIX"
  timeout 600 "$WINE_CMD" wineboot -u </dev/null || true
  wait_
  [ -f "$WINEPREFIX/system.reg" ] || die "the Wine prefix was not created ($WINEPREFIX)."
  # Private user folders instead of links to your own Documents, Desktop and so on.
  for l in "$C"/users/"$(id -un)"/*; do if [ -L "$l" ]; then rm "$l"; mkdir "$l"; fi; done
  wine_ reg add 'HKCU\Software\Wine\DllOverrides' /v winemenubuilder.exe /d '' /f
  # The disc's installer calls Wine's default (Windows 10) an unsupported "Windows NT".
  wine_ winecfg -v winxp
  wait_
  mark prefix
else echo "already done"; fi

# ---------------------------------------------------------------------------------------------
step "Installing the game from your disc (Blizzard's installer: it needs you)"
if ! done_ install; then
  if [ ! -f "$H_/disc/.windows-label" ]; then
    echo "unpacking the disc image..."
    rm -rf "$H_/disc" "$H_/disc.partial"
    7z x -y -bso0 -bsp0 -o"$H_/disc.partial" "$ISO"
    [ -f "$H_/disc.partial/install.exe" ] || die "no install.exe on the disc image; is it a Reign of Chaos disc?"
    # Wine takes the label and serial of drive D: from these two files.
    [ "$ISO_TESTED" = yes ] && echo be3ad0e6 > "$H_/disc.partial/.windows-serial"
    echo 'Warcraft III' > "$H_/disc.partial/.windows-label"
    mv "$H_/disc.partial" "$H_/disc"
  fi
  ln -sfn "$H_/disc" "$WINEPREFIX/dosdevices/d:"; rm -f "$WINEPREFIX/dosdevices/d::"
  wine_ reg add 'HKLM\Software\Wine\Drives' /v 'd:' /d cdrom /f
  # The installer's own log says when it is finished, wherever the game was put on drive C:.
  installed_dir() {
    local l
    while IFS= read -r -d '' l; do
      grep -aq 'Installation Successful' "$l" && { dirname "$l"; return 0; }
    done < <(find "$C" -name War3Inst.log -print0 2>/dev/null)
    return 1
  }
  if ! SRC="$(installed_dir)"; then
    cat <<'TXT'

  >>> Blizzard's installer is opening on the Pi's screen. <<<
  Choose Install Warcraft III, accept the license, type your name and the CD key of your copy,
  and keep the suggested folder. This script continues by itself when the installer is finished.

TXT
    ( "$WINE_CMD" start /wait /d 'D:\' 'D:\install.exe' </dev/null || true; wait_ ) &
    SETUP_PID=$!
    while kill -0 "$SETUP_PID" 2>/dev/null && ! SRC="$(installed_dir)"; do sleep 3; done
    if [ -z "${SRC:-}" ] && ! SRC="$(installed_dir)"; then
      needs "Blizzard's installer was closed before the game was installed. Run this script again and go through the installer to the end."
    fi
    echo "installed; closing the installer's menu"
    sleep 10
  fi
  stop_
  # Out of the prefix into the game home, with a link where the registry expects it.
  if [ ! -L "$SRC" ]; then
    rm -rf "$H_/game"; mv "$SRC" "$H_/game"; ln -s "$H_/game" "$SRC"
  fi
  [ -f "$H_/game/war3.mpq" ] || [ -f "$H_/game/War3.mpq" ] || die "the game's data file war3.mpq is missing in $H_/game."
  mark install
else echo "already done"; fi

# ---------------------------------------------------------------------------------------------
step "Applying Blizzard's 1.27b patch"
if ! done_ patch; then
  # A real copy, not hard links: the patcher may rewrite files in place. It is also the way back
  # if the patch is interrupted, without typing the CD key again.
  if [ ! -d "$H_/game.v100" ]; then
    rm -rf "$H_/game.v100.partial"; cp -a "$H_/game" "$H_/game.v100.partial"; mv "$H_/game.v100.partial" "$H_/game.v100"
  else
    rm -rf "$H_/game"; cp -a "$H_/game.v100" "$H_/game"
  fi
  ( "$WINE_CMD" start /wait /unix "$PATCH" </dev/null || true; wait_ ) &
  PATCH_PID=$!
  for _ in $(seq 1 300); do
    grep -aqs 'RESULT: Patch successful' "$H_/game/bnupdate.log" && break
    kill -0 "$PATCH_PID" 2>/dev/null || break
    sleep 2
  done
  # The patcher starts the game by itself, without the settings it needs here: stop it.
  sleep 5; stop_
  grep -aqs 'RESULT: Patch successful' "$H_/game/bnupdate.log" && is_patched "$H_/game" ||
    die "the patch did not finish (its log: $H_/game/bnupdate.log). Run the setup again to retry."
  echo "patched to 1.27b"
  mark patch
else echo "already done"; fi

# ---------------------------------------------------------------------------------------------
step "Installing LAV Filters for the movies"
LAV_AX="$C/Program Files (x86)/LAV Filters/x86/LAVSplitter.ax"
if ! done_ lav; then
  if [ ! -f "$LAV_AX" ]; then
    download "$LAV_URL" "$LAV_EXE" "$LAV_SHA"
    # Its installer refuses Windows XP; the game's prefix goes back to XP afterwards.
    wine_ winecfg -v win7; wait_
    rc=0; timeout 600 "$WINE_CMD" "$H_/downloads/$LAV_EXE" /VERYSILENT </dev/null || rc=$?
    wait_
    wine_ winecfg -v winxp; wait_
    [ "$rc" = 0 ] && [ -f "$LAV_AX" ] || die "the LAV Filters installer failed (exit $rc). Run the setup again to retry."
  fi
  echo "installed: $LAV_AX"
  mark lav
else echo "already done"; fi

# ---------------------------------------------------------------------------------------------
step "Settings and the side-bar helper"
if ! done_ settings; then
  B='HKCU\Software\Blizzard Entertainment\Warcraft III'
  wine_ reg add "$B\\Misc" /v seenintromovie /t REG_DWORD /d 1 /f     # start at the menu, not the intro
  wine_ reg add "$B\\Video" /v lockfb /t REG_DWORD /d 0 /f           # play.sh keeps it at 0
  # Left alone the game chooses high detail. A Pi 4 gets the low settings its speed was measured
  # with; a Pi 5 is fast enough for the game's own choice. Both can be changed in the game's options.
  case "$(tr -d '\0' </proc/device-tree/model 2>/dev/null)" in
    *"Raspberry Pi 5"*|*"Compute Module 5"*) ;;
    *) if ! grep -q '^"reswidth"=' "$WINEPREFIX/user.reg"; then
         for kv in reswidth=800 resheight=600 colordepth=32 refreshrate=60 texcolordepth=16 texquality=1 \
                   modeldetail=0 animquality=0 particles=0 lights=0 unitshadows=0 occlusion=0 spellfilter=2; do
           wine_ reg add "$B\\Video" /v "${kv%=*}" /t REG_DWORD /d "${kv#*=}" /f >/dev/null
         done
         echo "low detail settings for this Pi written"
       fi ;;
  esac
  # Wine scales the game's resolution to the whole screen; the display mode is left alone.
  wine_ reg add 'HKCU\Software\Wine\X11 Driver' /v EmulateModeset /d Y /f
  wine_ reg add 'HKCU\Software\Wine\X11 Driver' /v Managed /d N /f
  wait_
  mark settings
else echo "settings: already done"; fi
gcc -O2 -o "$H_/tools/sidebars" "$H_/tools/sidebars.c" -lX11
echo "built tools/sidebars"

# ---------------------------------------------------------------------------------------------
step "Adding the shortcuts"
install_shortcuts
write_installed

printf '\n==> Done\n'
cat <<TXT
Start the game with the shortcut "Warcraft III: Reign of Chaos", or:
  $H_/scripts/pi/play.sh        add --fps for a frame-rate counter
$H_/game.v100 is the game before the patch; it can be deleted.
Do not give $H_ to anyone: it holds your copy of the game, registered with your CD key.
This log: $LOG
TXT
