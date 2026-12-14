#!/usr/bin/env bash
# setup.sh: set up Star Wars: Battlefront (Classic, 2004) on a Raspberry Pi: a private copy of
# Hangover 11.16 (FEX for the 32-bit game), WineD3D rebuilt from Hangover's source with this
# project's small patch, and a small Direct3D 9 wrapper DLL built here. Guide: docs/NEW-PI-SETUP.md.
#
# Run it ON THE PI, from a copy of this folder, inside tmux:
#
#   tmux new -s setup
#   <this folder>/scripts/pi/setup.sh --installer ~/gog
#
#   --installer DIR   folder with your GOG offline installer (two files, keep them together):
#                       setup_star_wars_battlefront_1.3.7.4_(40999).exe and ...-1.bin
#   --home DIR        where the game is set up (default ~/swbf)
#   --allow-upgrades  continue even if apt wants to upgrade or remove installed packages
#                     (default: stop, so a Pi that also runs a server is not changed by surprise)
#   --no-desktop      do not install the shortcut (desktop and app menu)
#   --jobs N          parallel jobs for the Wine build (default 3)
#   --check           only check this Pi and the files, change nothing
#
# Standard wrapper interface (general-pi-wrappers README, "Setup interface"). Exit codes:
# 0 done, 1 failed (run again to resume), 2 usage error, 3 needs you (fix what it says, rerun).
# Every step leaves a marker in <home>/.setup/, so running the script again skips finished steps
# and resumes after a failure. Delete a marker to redo that step. Nothing outside the game home is
# changed except apt packages and the shortcut; the system's Wine (if any) is not touched. It uses
# sudo only for apt.
set -euo pipefail

INSTALLER_DIR=""; GAME_HOME="${SWBF_HOME:-$HOME/swbf}"; ALLOW_UPGRADES=0; DESKTOP=1; JOBS=3; CHECK=0
usage() { echo "$1" >&2; echo "usage: setup.sh [--installer DIR] [--home DIR] [--allow-upgrades] [--no-desktop] [--jobs N] [--check]" >&2; exit 2; }
while [ $# -gt 0 ]; do
  case "$1" in
    --installer) [ $# -ge 2 ] || usage "--installer needs a folder"; INSTALLER_DIR="$2"; shift 2 ;;
    --home) [ $# -ge 2 ] || usage "--home needs a folder"; GAME_HOME="$2"; shift 2 ;;
    --allow-upgrades) ALLOW_UPGRADES=1; shift ;;
    --no-desktop) DESKTOP=0; shift ;;
    --jobs) [ $# -ge 2 ] || usage "--jobs needs a number"; JOBS="$2"; shift 2 ;;
    --check) CHECK=1; shift ;;
    -h|--help) sed -n '2,25p' "$0"; exit 0 ;;
    *) usage "unknown option: $1" ;;
  esac
done
case "$JOBS" in ''|*[!0-9]*) usage "--jobs needs a number" ;; esac

REPO="$(cd "$(dirname "$0")/../.." && pwd)"
case "$GAME_HOME" in /*) ;; *) GAME_HOME="$PWD/$GAME_HOME" ;; esac
H="$GAME_HOME"
export SWBF_HOME="$H"
MARK="$H/.setup"
if [ "$CHECK" = 0 ]; then
  mkdir -p "$H/logs" "$MARK" "$H/downloads" "$H/build" "$H/tools" "$H/prefixes"
  LOG="$H/logs/setup-$(date +%Y%m%d-%H%M%S).log"
  exec > >(tee -a "$LOG") 2>&1
fi

# Pinned versions. These are what the working Pi uses; checksums from the official release pages.
HANGOVER_VER=11.16
HANGOVER_TAR="hangover_${HANGOVER_VER}_debian13_trixie_arm64.tar"
HANGOVER_URL="https://github.com/AndreRH/hangover/releases/download/hangover-${HANGOVER_VER}/${HANGOVER_TAR}"
HANGOVER_SHA=b5493f5903ab3c05f78bf4c03b06ac0005eb26f732437748c1592fefa45e861a
# Hangover's Wine source (tag hangover-11.16) and the commit it must be.
WINE_GIT=https://github.com/AndreRH/wine
WINE_TAG=hangover-11.16
WINE_COMMIT=628d1aeb09803d3fa9170023e7203060e955bfe8
WINE_PATCH=patches/wine-hangover-11.16-swbf.patch
# llvm-mingw: Hangover's own DLLs are built with it; Debian's clang 19 made i386 DLLs that hang
# under FEX (found with Empire Earth).
LLVM_MINGW=llvm-mingw-20261117-ucrt-ubuntu-22.04-aarch64
LLVM_MINGW_URL="https://github.com/mstorsjo/llvm-mingw/releases/download/20261117/${LLVM_MINGW}.tar.xz"
LLVM_MINGW_SHA=6d9442ead9ace3b3e4c3389bfef69f93f873305e0705e6cc60978ac895320872
# The GOG build the project was tested with: 1.3.7.4 (40999), both files.
GOG_SHA=(01d0637d8757c46065ab2daadbc092ba8497e01ac00d31b2698e2e943f2cc0d9
  1add5021977d0447ba6236eb2a36ab9bad798307c40c55f34de8aa0d5c09b853)
# libc6-dev is listed by name: apt installs without recommended packages here, and gcc only
# recommends it. python3 writes installed.json and the icon, and play.sh reads the player profile with it.
APT_PKGS=(innoextract tmux curl ca-certificates xz-utils patch git python3 wlr-randr
  gcc libc6-dev make flex bison pkg-config binutils)
# The Wine file this project rebuilds: build-tree path, and place under hangover/usr/lib/wine.
BUILT=("dlls/wined3d/i386-windows/wined3d.dll i386-windows/wined3d.dll")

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
  cd "$H/downloads"
  if [ ! -f "$2" ]; then
    curl -fL --retry 3 -o "$2.partial" "$1" || die "download failed: $1"
    mv "$2.partial" "$2"
  fi
  echo "$3  $2" | sha256sum -c - || die "checksum mismatch for $2; delete $H/downloads/$2 and retry."
}

find_installer() {
  shopt -s nullglob
  exes=("$INSTALLER_DIR"/setup_star_wars_battlefront_1*.exe)
  shopt -u nullglob
  [ ${#exes[@]} -eq 1 ] || needs "expected one setup_star_wars_battlefront_1*.exe in $INSTALLER_DIR, found ${#exes[@]}."
  BIN="${exes[0]%.exe}-1.bin"
  [ -f "$BIN" ] || needs "the installer's second file is missing: $(basename "$BIN"). Put both files in $INSTALLER_DIR."
}
hash_installer() {
  echo "Checking the installer checksums (takes a minute)..."
  if [ "$(sha256sum "${exes[0]}" | cut -d' ' -f1)" = "${GOG_SHA[0]}" ] &&
     [ "$(sha256sum "$BIN" | cut -d' ' -f1)" = "${GOG_SHA[1]}" ]; then T=yes; else T=no
    echo "WARNING: this is not the GOG build 1.3.7.4 (40999) the project was tested with. Continuing anyway."
  fi
  [ "$CHECK" = 1 ] || printf '%s %s\n' "$(basename "${exes[0]}")" "$T" > "$MARK/installer.txt"
  echo "installer: ${exes[0]} (tested build: $T)"
}

write_installed() {
  python3 -I - "$H/game.json" "$MARK/installer.txt" "$MARK/installed.json" "$H" <<'PY'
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

install_shortcuts() {
  [ "$DESKTOP" = 1 ] || { echo "skipped (--no-desktop)"; return 0; }
  local t f targets=("$HOME/.local/share/applications")
  [ -d "$HOME/Desktop" ] && targets+=("$HOME/Desktop")
  for t in "${targets[@]}"; do
    mkdir -p "$t"
    for f in "$H"/config/desktop/*.desktop; do
      sed "s#@GAME_HOME@#$H#g" "$f" > "$t/$(basename "$f")"
      chmod +x "$t/$(basename "$f")"
    done
  done
  echo "shortcuts in: ${targets[*]}"
}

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
FREE_GB=$(( $(df -Pk "$(existing_dir "$H")" | awk 'NR==2{print $4}') / 1024 / 1024 ))
[ "$FREE_GB" -ge 10 ] || done_ build || needs "needs about 10 GB free for $H; only ${FREE_GB} GB free."
[ "$CHECK" = 1 ] || sudo_ true || needs "needs sudo for apt."
[ -n "${WAYLAND_DISPLAY:-}" ] || [ -S "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/wayland-0" ] ||
  echo "NOTE: no Wayland desktop found. play.sh needs the Pi's labwc/Wayland desktop (it changes the display mode)."
echo "OK: $(tr -d '\0' </proc/device-tree/model 2>/dev/null), ${PRETTY_NAME}, ${FREE_GB} GB free, into $H"

GAME_EXE_PATH="$H/game/GameData/Battlefront.exe"
HAVE_GAME=0; [ -f "$GAME_EXE_PATH" ] && HAVE_GAME=1
if ! done_ game && [ "$HAVE_GAME" = 0 ]; then
  [ -n "$INSTALLER_DIR" ] || needs "give the folder with the GOG installer: --installer DIR"
  find_installer
fi
if [ "$CHECK" = 1 ]; then
  [ -f "$REPO/$WINE_PATCH" ] || die "$REPO/$WINE_PATCH is missing; run the script from a full copy of the project."
  if ! done_ apt; then
    need=($(missing_pkgs "${APT_PKGS[@]}"))
    if [ ${#need[@]} -gt 0 ]; then echo "apt will install: ${need[*]}"; apt_sim "${need[@]}"; fi
  fi
  done_ game || [ "$HAVE_GAME" = 1 ] || hash_installer
  printf '\nREADY: this Pi can run the setup.\n'; exit 0
fi

# Set up earlier without markers: keep what is already there. Saves and settings in game/ stay.
if ! done_ game && [ "$HAVE_GAME" = 1 ]; then echo "game folder already present: kept (saves and settings stay)."; mark game; fi
if ! done_ prefix && [ -f "$H/prefixes/hangover/system.reg" ]; then echo "Wine prefix already present: kept."; mark prefix; mark settings; fi

# ---------------------------------------------------------------------------------------------
step "Copying the project's scripts and config to $H"
if [ "$REPO" != "$H" ]; then
  for d in scripts config patches tools; do
    [ -d "$REPO/$d" ] || die "$REPO/$d is missing; run the script from a full copy of the project."
    mkdir -p "$H/$d"
    cp -r "$REPO/$d/." "$H/$d/"
  done
  [ -d "$REPO/docs" ] && { mkdir -p "$H/docs"; cp -r "$REPO/docs/." "$H/docs/"; }
  cp -f "$REPO/game.json" "$H/game.json"
  chmod +x "$H"/scripts/pi/*.sh
fi
[ -f "$H/$WINE_PATCH" ] || die "$H/$WINE_PATCH is missing."
echo "OK"

# ---------------------------------------------------------------------------------------------
step "Installing helper and build packages (apt, simulated first)"
if ! done_ apt; then
  need=($(missing_pkgs "${APT_PKGS[@]}"))
  if [ ${#need[@]} -eq 0 ]; then
    echo "all helper and build packages are installed."
  else
    sudo_ apt-get update
    apt_install "${need[@]}"
  fi
  mark apt
else echo "already done"; fi

# ---------------------------------------------------------------------------------------------
step "Unpacking Hangover $HANGOVER_VER (official release) into $H/hangover"
if ! done_ hangover; then
  download "$HANGOVER_URL" "$HANGOVER_TAR" "$HANGOVER_SHA"
  rm -rf "hangover-$HANGOVER_VER" && mkdir -p "hangover-$HANGOVER_VER" && tar -xf "$HANGOVER_TAR" -C "hangover-$HANGOVER_VER"
  D="$H/downloads/hangover-$HANGOVER_VER"
  DEBS=("$D/hangover-wine_${HANGOVER_VER}~trixie_arm64.deb" "$D/hangover-libwow64fex_${HANGOVER_VER}_arm64.deb")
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
  rm -rf "$H/hangover.partial"
  for d in "${DEBS[@]}"; do dpkg-deb -x "$d" "$H/hangover.partial"; done
  # Keep Hangover's originals of the files this project replaces (to compare or put back).
  for b in "${BUILT[@]}"; do
    set -- $b
    cp -f "$H/hangover.partial/usr/lib/wine/$2" "$H/hangover.partial/$(basename "$2").hangover-$HANGOVER_VER"
  done
  rm -rf "$H/hangover" && mv "$H/hangover.partial" "$H/hangover"
  "$H/hangover/usr/bin/wine" --version
  rm -rf "$H/downloads/hangover-$HANGOVER_VER"
  mark hangover
else echo "already done"; fi

# ---------------------------------------------------------------------------------------------
step "Unpacking llvm-mingw (the compiler for the 32-bit DLLs)"
if ! done_ llvm_mingw; then
  download "$LLVM_MINGW_URL" "$LLVM_MINGW.tar.xz" "$LLVM_MINGW_SHA"
  rm -rf "$H/tools/$LLVM_MINGW"
  tar -xf "$H/downloads/$LLVM_MINGW.tar.xz" -C "$H/tools"
  "$H/tools/$LLVM_MINGW/bin/i686-w64-mingw32-clang" --version | head -1
  rm -f "$H/downloads/$LLVM_MINGW.tar.xz"
  mark llvm_mingw
else echo "already done"; fi
export PATH="$H/tools/$LLVM_MINGW/bin:$PATH"

# ---------------------------------------------------------------------------------------------
step "Getting Hangover's Wine source ($WINE_TAG) and applying the project's patch"
SRC="$H/build/wine-hangover"
# An update can bring a changed patch: then Wine is patched and built again.
PATCH_SUM="$(sha256sum "$H/$WINE_PATCH" | cut -d' ' -f1)"
if done_ source && [ "$(cat "$MARK/patch.sha256" 2>/dev/null)" != "$PATCH_SUM" ]; then
  echo "the project's Wine patch has changed: building again."
  rm -f "$MARK/source.done" "$MARK/build.done"
fi
if ! done_ source; then
  rm -rf "$SRC"
  git clone --depth 1 --branch "$WINE_TAG" "$WINE_GIT" "$SRC"
  [ "$(git -C "$SRC" rev-parse HEAD)" = "$WINE_COMMIT" ] || die "the tag $WINE_TAG is not commit $WINE_COMMIT any more; not building from it."
  cd "$SRC"
  patch -p1 --dry-run < "$H/$WINE_PATCH" >/dev/null || die "the project's Wine patch does not apply."
  patch -p1 < "$H/$WINE_PATCH"
  echo "$PATCH_SUM" > "$MARK/patch.sha256"
  mark source
else echo "already done"; fi

# ---------------------------------------------------------------------------------------------
step "Building the patched WineD3D and the Direct3D 9 wrapper (a few minutes)"
BLD="$H/build/wine-build"
if ! done_ build; then
  rm -rf "$BLD" && mkdir -p "$BLD" && cd "$BLD"
  # Only one Windows DLL is built, so none of Wine's Unix libraries are needed.
  "$SRC/configure" --enable-archs=i386,aarch64 --disable-tests --without-x --without-wayland --without-opengl \
    --without-vulkan --without-freetype --without-fontconfig --without-gnutls --without-alsa --without-pulse \
    --without-dbus --without-udev --without-sdl --without-ffmpeg --without-gstreamer --without-cups \
    --without-sane --without-gphoto --without-pcap --without-netapi --without-krb5 --without-gssapi \
    --without-v4l2 --without-unwind --without-capi --without-opencl --without-usb --without-pcsclite \
    > "$H/logs/wine-configure.log" 2>&1 || { tail -20 "$H/logs/wine-configure.log"; die "Wine's configure failed (log: $H/logs/wine-configure.log)."; }
  grep -q '^i386_CC = i686-w64-mingw32-' Makefile || die "configure did not pick llvm-mingw for the 32-bit DLLs."
  targets=(); for b in "${BUILT[@]}"; do set -- $b; targets+=("$1"); done
  make -j"$JOBS" "${targets[@]}" > "$H/logs/wine-build.log" 2>&1 || { tail -30 "$H/logs/wine-build.log"; die "the Wine build failed (log: $H/logs/wine-build.log). Run the setup again to retry."; }
  mark build
else echo "already done"; fi
# Installed every time (cheap), so a re-unpacked Hangover copy gets them again.
for b in "${BUILT[@]}"; do
  set -- $b
  [ -f "$BLD/$1" ] || die "built file missing: $BLD/$1 (delete $MARK/build.done and rerun)."
  cp -f "$BLD/$1" "$H/hangover/usr/lib/wine/$2"
  echo "installed $2"
done
i686-w64-mingw32-clang -O2 -shared -o "$H/build/d3d9.dll" "$H/tools/d3d9nosync/d3d9nosync.c" \
  "$H/tools/d3d9nosync/d3d9.def" ||
  die "building tools/d3d9nosync failed."
echo "built d3d9.dll"

# ---------------------------------------------------------------------------------------------
step "Unpacking the game into $H/game (innoextract, no emulation)"
if ! done_ game; then
  hash_installer
  N="$H/game.partial"
  rm -rf "$N"
  innoextract --gog --silent -d "$N" "${exes[0]}"
  [ -f "$N/GameData/Battlefront.exe" ] || die "Battlefront.exe not found after unpacking."
  # GOG's own icon for the shortcut: the largest picture in the .ico is a PNG.
  python3 -I - "$N/app" "$H/icon.png" <<'PY' || echo "NOTE: no icon made; the shortcut gets a plain one."
import glob, struct, sys
d = open(glob.glob(sys.argv[1] + "/goggame-*.ico")[0], "rb").read()
best = max((struct.unpack_from("<II", d, 6 + 16 * i + 8) for i in range(struct.unpack_from("<H", d, 4)[0])))
png = d[best[1]:best[1] + best[0]]
assert png[:4] == b"\x89PNG"
open(sys.argv[2], "wb").write(png)
PY
  rm -rf "$N/app" "$N/tmp" "$N/commonappdata" "$N/__redist"   # parts of GOG's installer, not of the game
  chmod -R u+w "$N"; mkdir -p "$N/GameData/SaveGames"
  rm -rf "$H/game" && mv "$N" "$H/game"
  mark game
else echo "already done"; fi
# Every time (cheap). The game ships no d3d9.dll of its own, so nothing is replaced.
cp -f "$H/build/d3d9.dll" "$H/game/GameData/d3d9.dll"
echo "installed game/GameData/d3d9.dll"

# ---------------------------------------------------------------------------------------------
step "Creating the Wine prefix and doing what GOG's installer does (registry, serial)"
set -a
. "$H/config/pi-swbf.env"
. "$H/config/track-hangover.env"
set +a
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" DISPLAY="${DISPLAY:-:0}"
export WINEPREFIX WINEDEBUG=fixme-all WINEDLLOVERRIDES="mscoree=;mshtml="
if ! done_ prefix; then
  $WINE_CMD wineboot -u || true
  $WINESERVER_CMD -w
  [ -f "$WINEPREFIX/system.reg" ] || die "the Wine prefix was not created ($WINEPREFIX)."
  mark prefix
else echo "prefix: already done"; fi
if ! done_ settings; then
  # The registry values and the serial step in GOG's goggame-1668107107.script.
  APP="$($WINE_CMD winepath -w "$H/game" | tr -d '\r')"
  K='HKLM\Software\LucasArts\Star Wars Battlefront\1.0'
  $WINE_CMD reg add "$K" /v Installed /t REG_DWORD /d 1 /f /reg:32
  $WINE_CMD reg add "$K" /v Magic /t REG_DWORD /d 599929 /f /reg:32
  $WINE_CMD reg add "$K" /v BestOfPC /t REG_DWORD /d 20061010 /f /reg:32
  $WINE_CMD reg add "$K" /v ExePath /t REG_SZ /d "$APP\\GameData\\Battlefront.exe" /f /reg:32
  $WINE_CMD reg add "$K" /v InstallPath /t REG_SZ /d "$APP" /f /reg:32
  ( cd "$H/game/__support" && timeout 90 $WINE_CMD SWBFKey.exe ) || die "GOG's SWBFKey.exe failed (is the desktop logged in?)."
  $WINESERVER_CMD -w
  mark settings
else echo "settings: already done"; fi

# ---------------------------------------------------------------------------------------------
step "Adding the shortcut"
install_shortcuts
write_installed

printf '\n==> Done\n'
cat <<EOF
Start the game with the "Star Wars: Battlefront" shortcut, or:
  $H/scripts/pi/play.sh        full screen
  $H/scripts/pi/play.sh --fps  with a frame-rate counter
The build tree in $H/build (about 1 GB) can be deleted; the setup only needs it to rebuild.
This log: $LOG
EOF
