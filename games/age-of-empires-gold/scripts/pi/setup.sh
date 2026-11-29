#!/usr/bin/env bash
# setup.sh: set up Age of Empires: Gold Edition (owned CD ISO) on a Raspberry Pi 4:
# Hangover 11.16 with FEX (libwow64fex), cnc-ddraw 7.1.0.0, optional sandboxed UPatch HD 1.2-R4.
# Run it ON THE PI from a copy of this folder (any place), as your normal user:
#
#   scripts/pi/setup.sh --installer ~/aoe-iso
#
#   --installer DIR   folder holding your AOE.ISO (and optionally UPatch_HD_1.2-R4*.zip/.exe)
#   --home DIR        where the game is set up (default ~/aoeg)
#   --allow-upgrades  continue even if apt wants to upgrade or remove installed packages
#                     (default: stop, so a Pi that also runs a server is not changed by surprise)
#   --no-desktop      do not install the shortcut (desktop and app menu)
#   --jobs N          accepted for the standard interface; nothing is built for this game
#   --check           only check this Pi and the installer, change nothing
#
# Standard wrapper interface (general-pi-wrappers README, "Setup interface"). Exit codes:
# 0 done, 1 failed (run again to resume), 2 usage error, 3 needs you (fix what it says, rerun).
set -euo pipefail

INSTALLER_DIR=""; GAME_HOME="${AOEG_HOME:-$HOME/aoeg}"; ALLOW_UPGRADES=0; DESKTOP=1; JOBS=3; CHECK=0
usage() { echo "$1" >&2; echo "usage: setup.sh [--installer DIR] [--home DIR] [--allow-upgrades] [--no-desktop] [--jobs N] [--check]" >&2; exit 2; }
while [ $# -gt 0 ]; do
  case "$1" in
    --installer) [ $# -ge 2 ] || usage "--installer needs a folder"; INSTALLER_DIR="$2"; shift 2 ;;
    --home) [ $# -ge 2 ] || usage "--home needs a folder"; GAME_HOME="$2"; shift 2 ;;
    --allow-upgrades) ALLOW_UPGRADES=1; shift ;;
    --no-desktop) DESKTOP=0; shift ;;
    --jobs) [ $# -ge 2 ] || usage "--jobs needs a number"; JOBS="$2"; shift 2 ;;
    --check) CHECK=1; shift ;;
    -h|--help) sed -n '2,18p' "$0"; exit 0 ;;
    *) usage "unknown option: $1" ;;
  esac
done
case "$JOBS" in ''|*[!0-9]*) usage "--jobs needs a number" ;; esac

SRC="$(cd "$(dirname "$0")/../.." && pwd)"
case "$GAME_HOME" in /*) ;; *) GAME_HOME="$PWD/$GAME_HOME" ;; esac
H_="$GAME_HOME"; export AOEG_HOME="$H_"
MARK="$H_/.setup"
G="$H_/game"
if [ "$CHECK" = 0 ]; then
  mkdir -p "$MARK" "$H_/logs" "$H_/downloads" "$H_/prefixes" "$H_/installer"
  LOG="$H_/logs/setup-$(date +%Y%m%d-%H%M%S).log"
  exec > >(tee -a "$LOG") 2>&1
fi

HANGOVER_VER=11.16
HANGOVER_TAR="hangover_${HANGOVER_VER}_debian13_trixie_arm64.tar"
HANGOVER_URL="https://github.com/AndreRH/hangover/releases/download/hangover-${HANGOVER_VER}/${HANGOVER_TAR}"
HANGOVER_SHA=b5493f5903ab3c05f78bf4c03b06ac0005eb26f732437748c1592fefa45e861a
ISO_SHA=ea597eccd30cbc9ad600a8f91f516c0a6a5474bfe0f945726bd2028fd3d3bbab
APT_CMDS=("7z:7zip" "convert:imagemagick" "xdotool:xdotool" "bwrap:bubblewrap" "Xvfb:xvfb" "innoextract:innoextract" "curl:curl")
HANGOVER_PKGS=(hangover-wine hangover-libwow64fex)

STEPS=7; STEP=0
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
missing_pkgs() { local p; for p in "$@"; do dpkg -s "$p" >/dev/null 2>&1 || echo "$p"; done; }

apt_sim() {
  local sim
  sim=$(apt-get -s install --no-install-recommends "$@" 2>/dev/null) || die "apt-get -s install $* failed"
  if echo "$sim" | grep -qE '^(Remv|Inst [^ ]+ \[)'; then
    echo "$sim" | grep -E '^(Remv|Inst [^ ]+ \[)'
    [ "$ALLOW_UPGRADES" = 1 ] || needs "apt would upgrade or remove the packages above. Check them, then rerun with --allow-upgrades if that is fine."
  fi
}
apt_install() { apt_sim "$@"; sudo_ apt-get install -y --no-install-recommends "$@"; }

hash_iso() {
  if [ "$(sha256sum "$ISO_FILE" | cut -d' ' -f1)" = "$ISO_SHA" ]; then T=yes; else T=no
    echo "NOTE: this ISO is not the tested AOE.ISO image (SHA-256 differs); continuing."
  fi
  [ "$CHECK" = 1 ] || printf '%s %s\n' "$(basename "$ISO_FILE")" "$T" > "$MARK/installer.txt"
  echo "installer: $ISO_FILE (tested image: $T)"
}

write_installed() {
  python3 -I - "$H_/game.json" "$MARK/installer.txt" "$MARK/installed.json" "$H_" <<'PY'
import datetime, json, os, sys
g = json.load(open(sys.argv[1]))
name, tested = (open(sys.argv[2]).read().split() + ["", "unknown"])[:2] if os.path.exists(sys.argv[2]) else ("AOE.ISO", "unknown")
json.dump({"slug": g["slug"], "short_id": g["short_id"], "wrapper_version": g["wrapper"]["version"],
           "home": sys.argv[4], "installer": name, "installer_tested": tested,
           "installed": datetime.datetime.now().isoformat(timespec="seconds")},
          open(sys.argv[3], "w"), indent=2)
PY
  echo "recorded: $MARK/installed.json"
}

extract_icon() {
  local exe="$G/EMPIRESX.EXE" out="$H_/icon.png" tmpico
  [ -f "$exe" ] || return 1
  command -v convert >/dev/null 2>&1 || return 1
  tmpico="$(mktemp --suffix=.ico)"
  if python3 - "$exe" "$tmpico" <<'PY'
import struct, sys

data = open(sys.argv[1], 'rb').read()
pe = struct.unpack_from('<I', data, 0x3c)[0]
nsec = struct.unpack_from('<H', data, pe + 6)[0]
opt_sz = struct.unpack_from('<H', data, pe + 20)[0]
sec_off = pe + 24 + opt_sz
secs = []
for i in range(nsec):
    s = data[sec_off + i * 40:sec_off + (i + 1) * 40]
    vsz, va, rsz, ra = struct.unpack_from('<4I', s, 8)
    secs.append((va, max(vsz, rsz), ra))

def rva_off(rva):
    for va, sz, ra in secs:
        if va <= rva < va + sz:
            return ra + (rva - va)
    raise ValueError(f"bad rva {rva:#x}")

rsrc_rva, _ = struct.unpack_from('<2I', data, pe + 24 + 96 + 16)
rsrc_base = rva_off(rsrc_rva)

def parse_dir(dir_off):
    named, ids = struct.unpack_from('<2H', data, dir_off + 12)
    out = {}
    pos = dir_off + 16
    for _ in range(named + ids):
        name_or_id, off = struct.unpack_from('<2I', data, pos)
        pos += 8
        is_dir = bool(off & 0x80000000)
        target = rsrc_base + (off & 0x7fffffff)
        out[name_or_id] = (is_dir, target)
    return out

def get_leaf(entry):
    is_dir, off = entry
    while is_dir:
        d = parse_dir(off)
        first = sorted(d.keys())[0]
        is_dir, off = d[first]
    datarva, sz = struct.unpack_from('<2I', data, off)
    doff = rva_off(datarva)
    return data[doff:doff + sz]

root = parse_dir(rsrc_base)
grp_dir = parse_dir(root[14][1])
ico_dir = parse_dir(root[3][1])
grp_bytes = get_leaf(grp_dir[sorted(grp_dir.keys())[0]])
_, _, count = struct.unpack_from('<3H', grp_bytes, 0)
best = None
for i in range(count):
    w, h, cols, res, planes, bpp, sz, nid = struct.unpack_from('<4B2HIH', grp_bytes, 6 + i * 14)
    w2 = 256 if w == 0 else w
    h2 = 256 if h == 0 else h
    score = (w2 * h2, bpp, cols)
    if nid in ico_dir and (best is None or score > best[0]):
        img = get_leaf(ico_dir[nid])
        best = (score, (w, h, cols, res, planes, bpp, len(img), img))

if not best:
    sys.exit(1)
w, h, cols, res, planes, bpp, sz, img = best[1]
header = struct.pack('<3H4B2H2I', 0, 1, 1, w, h, cols, res, planes, bpp, sz, 22)
open(sys.argv[2], 'wb').write(header + img)
PY
  then
    convert "$tmpico" -resize 64x64 "$out" 2>/dev/null || cp -f "$tmpico" "$out"
    rm -f "$tmpico"
    [ -s "$out" ] && return 0
  fi
  rm -f "$tmpico"
  return 1
}

install_shortcuts() {
  [ "$DESKTOP" = 1 ] || { echo "skipped (--no-desktop)"; return 0; }
  local icon_line="Icon=applications-games"
  if extract_icon; then
    icon_line="Icon=$H_/icon.png"
    echo "icon extracted: $H_/icon.png"
  else
    echo "icon fallback: applications-games"
  fi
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
[ "$(getconf PAGESIZE)" = 4096 ] || needs "the kernel uses $(getconf PAGESIZE)-byte pages; Hangover needs 4 KB pages."
ISO_FILE=""
if [ -d "${INSTALLER_DIR:-}" ]; then
  ISO_FILE=$(find "$INSTALLER_DIR" -maxdepth 1 -type f -iname 'AOE.ISO' 2>/dev/null | head -1 || true)
fi
if [ ! -f "$G/EMPIRESX.EXE" ] && [ -z "$ISO_FILE" ] && [ -f "$H_/installer/AOE.ISO" ]; then
  ISO_FILE="$H_/installer/AOE.ISO"
fi
if ! done_ install_game && [ ! -f "$G/EMPIRESX.EXE" ]; then
  [ -n "$INSTALLER_DIR" ] || needs "give the folder with your AOE.ISO: --installer DIR"
  [ -n "$ISO_FILE" ] || needs "no AOE.ISO in $INSTALLER_DIR"
fi
FREE=$(df -Pk "$(existing_dir "$H_")" | awk 'NR==2{print $4}')
[ "$FREE" -gt 3000000 ] || done_ install_game || [ -f "$G/EMPIRESX.EXE" ] || needs "needs about 3 GB free in $H_ (disc + game ~0.5 GB, Wine prefix ~1.5 GB)"
echo "game home: $H_"
if [ "$CHECK" = 1 ]; then
  need=($(missing_apt))
  [ ${#need[@]} -eq 0 ] || { echo "apt will install: ${need[*]}"; apt_sim "${need[@]}"; }
  hneed=($(missing_pkgs "${HANGOVER_PKGS[@]}"))
  [ ${#hneed[@]} -eq 0 ] || echo "Hangover $HANGOVER_VER will be downloaded; apt will install: ${hneed[*]}"
  [ -z "$ISO_FILE" ] || hash_iso
  printf '\nREADY: this Pi can run the setup.\n'; exit 0
fi

step "Scripts and config into $H_"
if [ "$SRC" != "$H_" ]; then
  mkdir -p "$H_/scripts/pi" "$H_/config"
  cp -f "$SRC"/scripts/pi/*.sh "$H_/scripts/pi/"
  cp -rf "$SRC"/config/. "$H_/config/"
  cp -f "$SRC/game.json" "$H_/game.json"
  [ -f "$SRC/THIRD-PARTY-NOTICES.md" ] && cp -f "$SRC/THIRD-PARTY-NOTICES.md" "$H_/THIRD-PARTY-NOTICES.md"
fi
chmod +x "$H_"/scripts/pi/*.sh
echo "done"

step "Packages"
if ! done_ packages; then
  need=($(missing_apt))
  if [ ${#need[@]} -gt 0 ]; then
    sudo_ true || needs "needs sudo to install missing packages: ${need[*]}"
    apt_install "${need[@]}"
  else
    echo "required CLI tools are already installed."
  fi
  hneed=($(missing_pkgs "${HANGOVER_PKGS[@]}"))
  if [ ${#hneed[@]} -eq 0 ]; then
    echo "Hangover: $(dpkg-query -W -f='${Version}' hangover-wine) with FEX (libwow64fex) is installed."
  else
    sudo_ true || needs "needs sudo to install Hangover $HANGOVER_VER."
    cd "$H_/downloads"
    if [ ! -f "$HANGOVER_TAR" ]; then
      curl -fL --retry 3 -o "$HANGOVER_TAR.part" "$HANGOVER_URL" && mv -f "$HANGOVER_TAR.part" "$HANGOVER_TAR"
    fi
    echo "$HANGOVER_SHA  $HANGOVER_TAR" | sha256sum -c - || die "Hangover checksum mismatch; delete $H_/downloads/$HANGOVER_TAR and retry."
    mkdir -p "hangover-$HANGOVER_VER" && tar -xf "$HANGOVER_TAR" -C "hangover-$HANGOVER_VER"
    debs=()
    for p in "${hneed[@]}"; do
      d=$(ls "$H_/downloads/hangover-$HANGOVER_VER/${p}_"*_arm64.deb 2>/dev/null | head -1)
      [ -n "$d" ] || die "no ${p}_*_arm64.deb in Hangover $HANGOVER_VER archive"
      debs+=("$d")
    done
    apt_install "${debs[@]}"
  fi
  mark packages
else
  echo "already done"
fi

step "Unpack ISO and create Wine prefix"
set -a; . "$H_/config/pi4-aoeg.env"; . "$H_/config/track-hangover.env"; set +a
export DISPLAY="${DISPLAY:-${DISPLAY_NUM:-:0}}" XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
export WINEPREFIX WINEARCH HODLL WINEDEBUG=-all
if [ -f "$G/EMPIRESX.EXE" ] && [ -f "$WINEPREFIX/system.reg" ]; then
  echo "existing game and Wine prefix kept (saves and settings stay)."
  $WINE_CMD reg add 'HKCU\Software\Wine\WineDbg' /v ShowCrashDialog /t REG_DWORD /d 0 /f </dev/null >/dev/null 2>&1 || true
  $WINESERVER_CMD -k </dev/null >/dev/null 2>&1 || true
  [ -z "$ISO_FILE" ] || hash_iso
  mark extract_iso; mark prefix; mark install_game
else
  if ! done_ extract_iso; then
    [ -n "$ISO_FILE" ] || die "AOE.ISO not found"
    hash_iso
    rm -rf "$H_/disc"
    7z x -y -o"$H_/disc" "$ISO_FILE" >/dev/null
    [ -f "$H_/disc/AOESETUP.EXE" ] || die "AOESETUP.EXE missing after extracting AOE.ISO"
    mark extract_iso
  fi
  if ! done_ prefix; then
    [ -f "$WINEPREFIX/system.reg" ] || { $WINE_CMD wineboot -i </dev/null >/dev/null 2>&1 || true; $WINESERVER_CMD -w; }
    $WINE_CMD winecfg -v winxp </dev/null >/dev/null 2>&1 || true
    rm -f "$WINEPREFIX/dosdevices/d::"
    ln -sfn "$H_/disc" "$WINEPREFIX/dosdevices/d:"
    printf 'AOE\n' > "$H_/disc/.windows-label"
    $WINE_CMD reg add 'HKLM\Software\Wine\Drives' /v 'd:' /t REG_SZ /d cdrom /f </dev/null >/dev/null 2>&1
    $WINE_CMD reg add 'HKCU\Software\Wine\WineDbg' /v ShowCrashDialog /t REG_DWORD /d 0 /f </dev/null >/dev/null 2>&1 || true
    $WINESERVER_CMD -k </dev/null >/dev/null 2>&1 || true
    mark prefix
  fi
fi

step "Install game files"
if ! done_ install_game; then
  rm -f "$WINEPREFIX/dosdevices/d::"
  ln -sfn "$H_/disc" "$WINEPREFIX/dosdevices/d:"
  echo "Running AOESETUP.EXE in Wine desktop (complete the FULL install into the default C:\\Program Files (x86)\\Microsoft Games\\Age of Empires path, and close the installer when done)..."
  WINEDLLOVERRIDES="mscoree=;winegstreamer=" $WINE_CMD explorer /desktop=AOEG_SETUP,800x600 'D:\AOESETUP.EXE' </dev/null >/dev/null 2>&1 || true
  $WINESERVER_CMD -w </dev/null >/dev/null 2>&1 || true
  WINE_GAME="$WINEPREFIX/drive_c/Program Files (x86)/Microsoft Games/Age of Empires"
  [ -f "$WINE_GAME/EMPIRESX.EXE" ] || die "EMPIRESX.EXE not found at $WINE_GAME after AOESETUP.EXE"
  rm -rf "$G" "$G.pristine"
  mv "$WINE_GAME" "$G"
  ln -s "$G" "$WINE_GAME"
  cp -al "$G" "$G.pristine"
  mark install_game
else
  echo "already done"
fi

step "DirectDraw wrapper (cnc-ddraw 7.1.0.0) and optional UPatch HD"
if ! done_ cncddraw; then
  if grep -q cnc-ddraw "$G/ddraw.ini" 2>/dev/null; then
    echo "cnc-ddraw already present: kept."
  else
    GAME_DIRS=game "$H_/scripts/pi/install-cnc-ddraw.sh"
  fi
  mark cncddraw
else
  echo "already done"
fi
UPATCH_ARCHIVE=""
if [ -d "${INSTALLER_DIR:-}" ]; then
  UPATCH_ARCHIVE=$(ls "$INSTALLER_DIR"/UPatch* 2>/dev/null | head -1 || true)
fi
[ -n "$UPATCH_ARCHIVE" ] || UPATCH_ARCHIVE=$(ls "$H_"/installer/UPatch* 2>/dev/null | head -1 || true)
if [ ! -f "$G/up.dll" ] && [ -n "$UPATCH_ARCHIVE" ] && [ -x "$H_/scripts/pi/apply-upatch.sh" ]; then
  echo "Optional UPatch HD archive found ($UPATCH_ARCHIVE): applying true 1280x720..."
  "$H_/scripts/pi/apply-upatch.sh" install "$UPATCH_ARCHIVE"
fi

step "Desktop shortcut and record"
install_shortcuts
write_installed

printf '\n==> Done\n'
echo "Start the game with the 'Age of Empires Gold' desktop shortcut or: $H_/scripts/pi/play.sh"