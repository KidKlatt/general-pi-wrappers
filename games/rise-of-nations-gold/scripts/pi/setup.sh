#!/usr/bin/env bash
# setup.sh: set up Rise of Nations: Gold Edition (base game and Thrones and Patriots) on a Raspberry
# Pi, the same way as the working Pi 5 and Pi 4: a private copy of Hangover 11.16 (FEX for the
# 32-bit game), five Wine files rebuilt from Hangover's source with this project's patch, Wine's
# Wayland driver full screen through play.sh. Guide: docs/NEW-PI-SETUP.md.
#
# Run it ON THE PI, from a copy of this folder, inside tmux:
#
#   tmux new -s setup
#   <this folder>/scripts/pi/setup.sh --installer ~/ron-files
#
#   --installer DIR   folder holding the files you supply. All four are required:
#                       - images (.iso) of your two discs, RONGOLD1 and RONGOLD2
#                       - a patched nations.exe and a patched patriots.exe
#   --home DIR        where the game is set up (default ~/ron)
#   --allow-upgrades  continue even if apt wants to upgrade or remove installed packages
#                     (default: stop, so a Pi that also runs a server is not changed by surprise)
#   --no-desktop      do not install the shortcuts (desktop and app menu)
#   --jobs N          parallel jobs for the Wine build (default 3)
#   --check           only check this Pi and the files, change nothing
#
# Standard wrapper interface (general-pi-wrappers README, "Setup interface"). Exit codes:
# 0 done, 1 failed (run again to resume), 2 usage error, 3 needs you (fix what it says, rerun).
# Every step leaves a marker in <home>/.setup/, so running the script again skips finished steps
# and resumes after a failure. Delete a marker to redo that step. Nothing outside the game home is
# changed except apt packages and the shortcuts; the system's Wine (if any) is not touched. It uses
# sudo only for apt.
set -euo pipefail

INSTALLER_DIR=""; GAME_HOME="${RON_HOME:-$HOME/ron}"; ALLOW_UPGRADES=0; DESKTOP=1; JOBS=3; CHECK=0
usage() { echo "$1" >&2; echo "usage: setup.sh [--installer DIR] [--home DIR] [--allow-upgrades] [--no-desktop] [--jobs N] [--check]" >&2; exit 2; }
while [ $# -gt 0 ]; do
  case "$1" in
    --installer) [ $# -ge 2 ] || usage "--installer needs a folder"; INSTALLER_DIR="$2"; shift 2 ;;
    --home) [ $# -ge 2 ] || usage "--home needs a folder"; GAME_HOME="$2"; shift 2 ;;
    --allow-upgrades) ALLOW_UPGRADES=1; shift ;;
    --no-desktop) DESKTOP=0; shift ;;
    --jobs) [ $# -ge 2 ] || usage "--jobs needs a number"; JOBS="$2"; shift 2 ;;
    --check) CHECK=1; shift ;;
    -h|--help) sed -n '2,27p' "$0"; exit 0 ;;
    *) usage "unknown option: $1" ;;
  esac
done
case "$JOBS" in ''|*[!0-9]*) usage "--jobs needs a number" ;; esac

REPO="$(cd "$(dirname "$0")/../.." && pwd)"
case "$GAME_HOME" in /*) ;; *) GAME_HOME="$PWD/$GAME_HOME" ;; esac
H="$GAME_HOME"
export RON_HOME="$H"
MARK="$H/.setup"
if [ "$CHECK" = 0 ]; then
  mkdir -p "$H/logs" "$MARK" "$H/downloads" "$H/build" "$H/tools" "$H/prefixes" "$H/cache"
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
WINE_PATCH=patches/wine-hangover-11.16-ron.patch
# llvm-mingw: Hangover's own DLLs are built with it; Debian's clang 19 made i386 DLLs that hang
# under FEX (found with Empire Earth).
LLVM_MINGW=llvm-mingw-20261117-ucrt-ubuntu-22.04-aarch64
LLVM_MINGW_URL="https://github.com/mstorsjo/llvm-mingw/releases/download/20261117/${LLVM_MINGW}.tar.xz"
LLVM_MINGW_SHA=6d9442ead9ace3b3e4c3389bfef69f93f873305e0705e6cc60978ac895320872
# The disc images the project was tested with; other images of the same discs only give a note.
ISO_SHA=(0089cd3ff686b825d428561c9a4a116853aeefd9822a18153d179c9061f19569
  734dd9d6b9f9d871d469d17acadb2a63b9547c2076012bfebe0ef4daa44c919d)
# libc6-dev is listed by name: apt installs without recommended packages here, and gcc only
# recommends it. python3 merges the disc folders and writes installed.json.
APT_PKGS=(7zip tmux curl ca-certificates xz-utils patch git winetricks cabextract python3 wlr-randr
  gcc libc6-dev make flex bison pkg-config binutils
  libx11-dev libegl-dev libgl-dev libwayland-dev libxkbcommon-dev libxkbregistry-dev)
# The five files this project rebuilds: build-tree path, and place under hangover/usr.
BUILT=(
  "dlls/opengl32/opengl32.so                lib/wine/aarch64-unix/opengl32.so"
  "dlls/winewayland.drv/winewayland.so      lib/wine/aarch64-unix/winewayland.so"
  "server/wineserver                        bin/wineserver"
  "dlls/wined3d/i386-windows/wined3d.dll    lib/wine/i386-windows/wined3d.dll"
  "dlls/opengl32/i386-windows/opengl32.dll  lib/wine/i386-windows/opengl32.dll")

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

# The four files the user supplies, in the installer folder or one level below. The discs are
# recognised by their volume label, the executables by name.
find_installer() {
  local f l miss=()
  DISC=("" ""); EXE=("" "")
  [ -d "$INSTALLER_DIR" ] || needs "no such folder: $INSTALLER_DIR"
  while IFS= read -r -d '' f; do
    case "${f,,}" in
      *.iso) l="$(dd if="$f" bs=1 skip=32808 count=32 2>/dev/null | tr -d '\0 ')"
             case "$l" in RONGOLD1) DISC[0]="$f" ;; RONGOLD2) DISC[1]="$f" ;; esac ;;
      */nations.exe) EXE[0]="$f" ;;
      */patriots.exe) EXE[1]="$f" ;;
    esac
  done < <(find "$INSTALLER_DIR" -maxdepth 2 -type f \( -iname '*.iso' -o -iname '*.exe' \) -print0)
  [ -n "${DISC[0]}" ] || miss+=("disc 1 image (.iso, volume label RONGOLD1)")
  [ -n "${DISC[1]}" ] || miss+=("disc 2 image (.iso, volume label RONGOLD2)")
  [ -n "${EXE[0]}" ] || miss+=("patched nations.exe")
  [ -n "${EXE[1]}" ] || miss+=("patched patriots.exe")
  [ ${#miss[@]} -eq 0 ] || needs "missing in $INSTALLER_DIR:
$(printf '  - %s\n' "${miss[@]}")
You supply these yourself: images of your own two discs and a patched copy of both executables."
}
hash_installer() {
  local i T=yes
  echo "Checking the disc images (takes a minute)..."
  for i in 0 1; do
    [ "$(sha256sum "${DISC[$i]}" | cut -d' ' -f1)" = "${ISO_SHA[$i]}" ] || { T=no; echo "NOTE: $(basename "${DISC[$i]}") is not the image the project was tested with. Continuing anyway."; }
    echo "disc $((i+1)): ${DISC[$i]}"
  done
  echo "executables: ${EXE[0]}, ${EXE[1]}"
  [ "$CHECK" = 1 ] || printf '%s\n%s\n' "$T" "$(basename "${DISC[0]}"), $(basename "${DISC[1]}")" > "$MARK/installer.txt"
}

write_installed() {
  python3 -I - "$H/game.json" "$MARK/installer.txt" "$MARK/installed.json" "$H" <<'PY'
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
  echo "NOTE: no Wayland desktop found. The game runs on Wine's Wayland driver and needs the Pi's labwc/Wayland desktop."
echo "OK: $(tr -d '\0' </proc/device-tree/model 2>/dev/null), ${PRETTY_NAME}, ${FREE_GB} GB free, into $H"

GAME_EXE_PATH="$H/game/nations.exe"
HAVE_GAME=0; [ -f "$GAME_EXE_PATH" ] && HAVE_GAME=1
if ! done_ game && [ "$HAVE_GAME" = 0 ]; then
  [ -n "$INSTALLER_DIR" ] || needs "give the folder with your disc images and patched executables: --installer DIR"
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
if ! done_ prefix && [ -f "$H/prefixes/hangover/system.reg" ]; then
  # A working prefix has its fonts, MSXML, install path and settings (and the product keys) already.
  echo "Wine prefix already present: kept (product keys, settings)."; for m in prefix fonts msxml settings; do mark $m; done
fi

# ---------------------------------------------------------------------------------------------
step "Copying the project's scripts and config to $H"
if [ "$REPO" != "$H" ]; then
  for d in scripts config patches; do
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
    cp -f "$H/hangover.partial/usr/$2" "$H/hangover.partial/$(basename "$2").hangover-$HANGOVER_VER"
  done
  rm -rf "$H/hangover" && mv "$H/hangover.partial" "$H/hangover"
  "$H/hangover/usr/bin/wine" --version
  rm -rf "$H/downloads/hangover-$HANGOVER_VER"
  mark hangover
else echo "already done"; fi

# ---------------------------------------------------------------------------------------------
step "Unpacking llvm-mingw (the compiler for the 32-bit Wine DLLs)"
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
if ! done_ source; then
  rm -rf "$SRC"
  git clone --depth 1 --branch "$WINE_TAG" "$WINE_GIT" "$SRC"
  [ "$(git -C "$SRC" rev-parse HEAD)" = "$WINE_COMMIT" ] || die "the tag $WINE_TAG is not commit $WINE_COMMIT any more; not building from it."
  cd "$SRC"
  patch -p1 --dry-run < "$H/$WINE_PATCH" >/dev/null || die "the project's Wine patch does not apply."
  patch -p1 < "$H/$WINE_PATCH"
  mark source
else echo "already done"; fi

# ---------------------------------------------------------------------------------------------
step "Building the five patched Wine files (the longest step)"
BLD="$H/build/wine-build"
if ! done_ build; then
  rm -rf "$BLD" && mkdir -p "$BLD" && cd "$BLD"
  "$SRC/configure" --enable-archs=i386,aarch64 --disable-tests --without-freetype --without-gnutls \
    --without-cups --without-sane --without-gphoto --without-pcap --without-netapi --without-krb5 \
    --without-gssapi --without-v4l2 --without-unwind --without-capi --without-opencl --without-usb \
    --without-pcsclite > "$H/logs/wine-configure.log" 2>&1 || { tail -20 "$H/logs/wine-configure.log"; die "Wine's configure failed (log: $H/logs/wine-configure.log)."; }
  grep -q '^#define SONAME_LIBEGL ' include/config.h || die "configure found no EGL (apt libegl-dev); the Wayland driver's OpenGL would not work."
  grep -q '^XKBCOMMON_LIBS = -lxkbcommon' Makefile || die "configure found no xkbcommon (apt libxkbcommon-dev); Wine's Wayland driver would not be built."
  grep -q '^i386_CC = i686-w64-mingw32-' Makefile || die "configure did not pick llvm-mingw for the 32-bit DLLs."
  targets=(); for b in "${BUILT[@]}"; do set -- $b; targets+=("$1"); done
  make -j"$JOBS" "${targets[@]}" > "$H/logs/wine-build.log" 2>&1 || { tail -30 "$H/logs/wine-build.log"; die "the Wine build failed (log: $H/logs/wine-build.log). Run the setup again to retry."; }
  strip --strip-debug dlls/opengl32/opengl32.so dlls/winewayland.drv/winewayland.so server/wineserver
  mark build
else echo "already done"; fi
# Installed every time (cheap), so a re-unpacked Hangover copy gets them again.
for b in "${BUILT[@]}"; do
  set -- $b
  [ -f "$BLD/$1" ] || die "built file missing: $BLD/$1 (delete $MARK/build.done and rerun)."
  cp -f "$BLD/$1" "$H/hangover/usr/$2"
  echo "installed $2"
done

# ---------------------------------------------------------------------------------------------
step "Unpacking the two discs into $H/game"
if ! done_ game; then
  hash_installer
  D="$H/build/discs"; N="$H/game.partial"
  rm -rf "$D" "$N"; mkdir -p "$D/1" "$D/2" "$D/cabs" "$N"
  7z x -y -bso0 -bsp0 -o"$D/1" "${DISC[0]}"
  7z x -y -bso0 -bsp0 -o"$D/2" "${DISC[1]}"
  for c in "$D"/1/FilesCab/*.CAB "$D"/2/FilesCab/*.CAB; do
    echo "  $(basename "$c")"; cabextract -q -d "$D/cabs" "$c"
  done
  # The discs spell some folders in two ways (SOUNDS/sounds, THRONES AND PATRIOTS/Thrones and
  # Patriots). Windows sees one folder; merge them, or the expansion does not find its data.
  python3 -I - "$N" "$D/cabs" "$D/1/Files" "$D/2/Files" <<'PY'
import os, shutil, sys
dst = sys.argv[1]
seen = {}                                   # lower-case relative path -> real path
def place(rel):
    cur, key = dst, ""
    for part in rel.split(os.sep):
        key += "/" + part.lower()
        cur = seen.setdefault(key, os.path.join(cur, part))
    return cur
n = 0
for src in sys.argv[2:]:
    for d, _, files in os.walk(src):
        for f in files:
            p = os.path.join(d, f)
            to = place(os.path.relpath(p, src))
            os.makedirs(os.path.dirname(to), exist_ok=True)
            shutil.move(p, to)
            n += 1
print(f"  {n} files")
PY
  # What the disc's own installer puts beside the game: Microsoft's product key and licence
  # dialogs, and the Visual C++ 6 runtime they need.
  for f in mgspid.dll PidGen.dll EBUEula.dll mgspidx.dll PidGenx.dll Eulaxp1.dll eulaxp1.rtf; do cp -f "$D/1/$f" "$N/"; done
  cabextract -q -d "$N" -F mfc42.dll "$D/1/redist/vcredist.exe"
  cabextract -q -d "$N" -F msvcrt.dll "$D/1/redist/vcredist.exe"
  mkdir -p "$H/build/redist/fonts"
  cp -f "$D"/1/Fonts/*.[tT][tT][fF] "$H/build/redist/fonts/"; cp -f "$D/1/redist/msxmlenu.msi" "$H/build/redist/"
  cp -f "${EXE[0]}" "$N/nations.exe"; cp -f "${EXE[1]}" "$N/patriots.exe"
  chmod -R u+w "$N"; rm -rf "$D" "$H/game"; mv "$N" "$H/game"
  mark game
else echo "already done"; fi

# ---------------------------------------------------------------------------------------------
step "Creating the Wine prefix (fonts from the web and the disc, MSXML from the disc)"
set -a
. "$H/config/pi-ron.env"
. "$H/config/track-hangover.env"
set +a
export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" DISPLAY="${DISPLAY:-:0}"
export WINEPREFIX WINEDEBUG=fixme-all WINEDLLOVERRIDES="mscoree=;mshtml="
U="$WINEPREFIX/drive_c/users/$(id -un)"
if ! done_ prefix; then
  $WINE_CMD wineboot -u || true
  $WINESERVER_CMD -w
  [ -f "$WINEPREFIX/system.reg" ] || die "the Wine prefix was not created ($WINEPREFIX)."
  # Saves go to Documents/My Games: a real folder in the prefix, not a link to your own Documents.
  if [ -L "$U/Documents" ]; then rm "$U/Documents"; mkdir "$U/Documents"; fi
  mark prefix
else echo "prefix: already done"; fi
if ! done_ fonts; then
  # Without Microsoft's core fonts the product key dialog takes only 4 of the 5 characters per field.
  WINE="$WINE_CMD" WINESERVER="$WINESERVER_CMD" XDG_CACHE_HOME="$H/cache" winetricks -q corefonts
  cp -f "$H"/build/redist/fonts/* "$WINEPREFIX/drive_c/windows/Fonts/"
  $WINESERVER_CMD -w
  mark fonts
else echo "fonts: already done"; fi
if ! done_ msxml; then
  $WINE_CMD msiexec /i "$($WINE_CMD winepath -w "$H/build/redist/msxmlenu.msi" | tr -d '\r')" /qn
  $WINESERVER_CMD -w
  [ -f "$WINEPREFIX/drive_c/windows/syswow64/msxml4.dll" ] || die "MSXML 4 was not installed."
  mark msxml
else echo "MSXML: already done"; fi
if ! done_ settings; then
  # The install path both games look up at start.
  GAME_WIN="$($WINE_CMD winepath -w "$H/game" | tr -d '\r')"
  for k in RiseOfNations RiseOfNationsExpansion; do
    $WINE_CMD reg add "HKLM\\SOFTWARE\\Microsoft\\Microsoft Games\\$k\\1.0" /v "EXE Path" /t REG_SZ /d "$GAME_WIN" /f /reg:32
  done
  $WINESERVER_CMD -w
  # The tested game settings; the game adds the rest. ForceAGPVBs=1 is several times faster here.
  # The resolution can be changed in the game's options.
  INI="$U/AppData/Roaming/Microsoft Games/Rise of Nations/rise2.ini"
  if [ ! -f "$INI" ]; then
    mkdir -p "$(dirname "$INI")"
    printf '%s\r\n' '[RISE OF NATIONS]' 'Windowed Width=1280' 'Windowed Height=768' 'FullScreen=1' 'VSync=1' \
      'AllowAllResolutions=1' 'SkipIntroMovies=1' 'ForceAGPVBs=1' 'RenderMinimap=1' > "$INI"
  fi
  mark settings
else echo "settings: already done"; fi

# ---------------------------------------------------------------------------------------------
step "Adding the shortcuts"
install_shortcuts
write_installed

printf '\n==> Done\n'
cat <<EOF
Start the game with a shortcut, or:
  $H/scripts/pi/play.sh              Rise of Nations
  $H/scripts/pi/play.sh --expansion  Thrones and Patriots
  add --fps for a frame-rate counter
The first start of each game asks for its product key (from your own copy) and shows the licence.
The build folder $H/build (about 1 GB) can be deleted; the setup only needs it to rebuild.
This log: $LOG
EOF
