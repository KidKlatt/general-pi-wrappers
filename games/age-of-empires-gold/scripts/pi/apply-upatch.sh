#!/usr/bin/env bash
# apply-upatch.sh install|remove [archive]: toggle UPatch HD 1.2 (Release 4) at true 1280x720 16:9
# in ~/aoeg/game. Approved by the human 2026-11-27 (sandboxed extraction from user-supplied
# UPatch_HD_1.2-R4.1.zip; ~/aoeg/game.pristine is hard-linked and never touched).
# UPatch HD files live in ~/aoeg/upatch/1280x720/ (EMPIRESX.EXE$2 MD5 20c12ef7c297f6e93d54ae813b7f9c44).
# If ~/aoeg/upatch/1280x720/ is not staged yet, installs automatically from the zip/exe in
# ~/aoeg/installer/UPatch_HD_1.2-R4.1.zip (or passed archive path) inside scripts/pi/sandbox.sh.
# Replaced vanilla files are backed up in ~/aoeg/upatch/backup-installed/ with unlink-before-write.
# cnc-ddraw maintas is toggled: true (unstretched 16:9 1280x720) on install, false on remove.
set -eu
AOEG_HOME="${AOEG_HOME:-$HOME/aoeg}"
if [ -f "$AOEG_HOME/config/track-hangover.env" ]; then
  set -a; . "$AOEG_HOME/config/track-hangover.env"; set +a
fi
RES="${RES:-1280x720}"
G="$AOEG_HOME/game"
U="$AOEG_HOME/upatch/$RES"
B="$AOEG_HOME/upatch/backup-installed"
M="$AOEG_HOME/upatch/installed-files.txt"
WINEPREFIX="${WINEPREFIX:-$AOEG_HOME/prefixes/hangover}"
WINECMD="${WINE_CMD:-${WINECMD:-/usr/bin/wine}}"
WINESERVER_CMD="${WINESERVER_CMD:-/usr/bin/wineserver}"
REG10='HKLM\SOFTWARE\Wow6432Node\Microsoft\Microsoft Games\Age of Empires Expansion\1.0'
REG11='HKLM\SOFTWARE\Wow6432Node\Microsoft\Microsoft Games\Age of Empires Expansion\1.1'

setaspect() {
  local t
  [ -f "$G/ddraw.ini" ] || return 0
  t="$(mktemp)"
  sed "s/^maintas=.*/maintas=$1/" "$G/ddraw.ini" > "$t"
  rm -f "$G/ddraw.ini"
  cp "$t" "$G/ddraw.ini"
  rm -f "$t"
}

stage_from_archive() {
  local src="${1:-}"
  [ -n "$src" ] || src=$(ls "$AOEG_HOME"/installer/UPatch* 2>/dev/null | head -1 || true)
  [ -n "$src" ] && [ -f "$src" ] || { echo "missing $U and no UPatch archive in $AOEG_HOME/installer"; exit 2; }
  local sb_in="$AOEG_HOME/sandbox/upatch/root/in"
  local sb_un="$AOEG_HOME/sandbox/upatch/root/unpacked"
  local sb_col="$AOEG_HOME/sandbox/upatch/root/col"
  mkdir -p "$sb_in" "$sb_un" "$sb_col" "$U"
  rm -rf "$sb_un"/* "$sb_col"/*
  case "$src" in
    *.zip) 7z x -y -o"$sb_in" "$src" >/dev/null ;;
    *.exe) cp -f "$src" "$sb_in/" ;;
    *) echo "unsupported UPatch archive: $src"; exit 2 ;;
  esac
  local exe
  exe=$(basename "$(ls "$sb_in"/*Setup*.exe 2>/dev/null | head -1)")
  [ -n "$exe" ] || { echo "Setup.exe not found inside $src"; exit 2; }
  SB="$AOEG_HOME/sandbox/upatch" "$AOEG_HOME/scripts/pi/sandbox.sh" shell innoextract -e -m -q -d /home/admin/unpacked "/home/admin/in/$exe"
  SB="$AOEG_HOME/sandbox/upatch" "$AOEG_HOME/scripts/pi/sandbox.sh" shell innoextract -e -m --collisions=rename-all -I "app/EMPIRESX.EXE" -q -d /home/admin/col "/home/admin/in/$exe"
  cp -a "$sb_un/app/." "$U/"
  rm -f "$U/EMPIRESX.EXE"
  cp "$sb_col/app/"'EMPIRESX.EXE$2' "$U/EMPIRESX.EXE"
  echo "20c12ef7c297f6e93d54ae813b7f9c44  $U/EMPIRESX.EXE" | md5sum -c -
}

case "${1:-}" in
  install)
    [ "$RES" = 1280x720 ] || { echo "RES=$RES unsupported (expected 1280x720)"; exit 2; }
    if [ ! -f "$U/EMPIRESX.EXE" ] || [ ! -f "$U/up.dll" ]; then
      stage_from_archive "${2:-}"
    fi
    [ -d "$G" ] || { echo "missing $G"; exit 2; }
    mkdir -p "$B" "$G/screenshots"
    : > "$M.new"
    while IFS= read -r -d '' src; do
      rel="${src#$U/}"
      dst="$G/$rel"
      mkdir -p "$(dirname "$dst")"
      if [ -e "$dst" ] && [ ! -e "$M" ]; then
        if [ ! -e "$B/$rel" ]; then
          mkdir -p "$(dirname "$B/$rel")"
          cp -p "$dst" "$B/$rel"
        fi
      fi
      if [ ! -e "$dst" ] || { [ -e "$M" ] && grep -qxF "$rel" "$M"; }; then
        echo "$rel" >> "$M.new"
      fi
      rm -f "$dst"
      cp -p "$src" "$dst"
    done < <(find "$U" -type f -print0 | sort -z)
    mv -f "$M.new" "$M"
    setaspect true
    WINPATH="$(WINEPREFIX="$WINEPREFIX" /usr/bin/winepath -w "$G" 2>/dev/null || echo 'Z:\home\admin\aoeg\game')"
    WINEPREFIX="$WINEPREFIX" "$WINECMD" reg add "$REG10" /v "EXE Path" /t REG_SZ /d "$WINPATH" /f </dev/null >/dev/null 2>&1
    WINEPREFIX="$WINEPREFIX" "$WINECMD" reg add "$REG11" /v Ver /t REG_DWORD /d 12004 /f </dev/null >/dev/null 2>&1
    WINEPREFIX="$WINEPREFIX" "$WINECMD" reg add "$REG11" /v ResNum /t REG_DWORD /d 2 /f </dev/null >/dev/null 2>&1
    WINEPREFIX="$WINEPREFIX" "$WINECMD" reg add "$REG11" /v Wnd /t REG_DWORD /d 0 /f </dev/null >/dev/null 2>&1
    WINEPREFIX="$WINEPREFIX" "$WINECMD" reg add "$REG11" /v EditorEnh /t REG_DWORD /d 1 /f </dev/null >/dev/null 2>&1
    WINEPREFIX="$WINEPREFIX" "$WINECMD" reg add "$REG11" /v EnableHU /t REG_DWORD /d 1 /f </dev/null >/dev/null 2>&1
    WINEPREFIX="$WINEPREFIX" "$WINECMD" reg add "$REG11" /v EnableHT /t REG_DWORD /d 1 /f </dev/null >/dev/null 2>&1
    WINEPREFIX="$WINEPREFIX" "$WINECMD" reg add "$REG11" /v ImproveRC /t REG_DWORD /d 1 /f </dev/null >/dev/null 2>&1
    WINEPREFIX="$WINEPREFIX" "$WINECMD" reg add "$REG11" /v LangNum /t REG_DWORD /d 0 /f </dev/null >/dev/null 2>&1
    WINEPREFIX="$WINEPREFIX" "$WINECMD" reg add "$REG11" /v DisableStartupV /t REG_DWORD /d 1 /f </dev/null >/dev/null 2>&1
    WINEPREFIX="$WINEPREFIX" "$WINECMD" reg add "$REG11" /v DisableTS /t REG_DWORD /d 0 /f </dev/null >/dev/null 2>&1
    WINEPREFIX="$WINEPREFIX" "$WINECMD" reg add 'HKCU\Software\Wine\WineDbg' /v ShowCrashDialog /t REG_DWORD /d 0 /f </dev/null >/dev/null 2>&1
    WINEPREFIX="$WINEPREFIX" "$WINESERVER_CMD" -k </dev/null >/dev/null 2>&1 || true
    echo "installed UPatch HD ($RES); maintas=true; Ver=12004; ResNum=2; EXE Path=$WINPATH"
    ;;
  remove)
    if [ -f "$M" ]; then
      while IFS= read -r rel; do
        [ -n "$rel" ] && rm -f "$G/$rel"
      done < "$M"
      rm -f "$M"
    fi
    if [ -d "$B" ]; then
      while IFS= read -r -d '' src; do
        rel="${src#$B/}"
        dst="$G/$rel"
        mkdir -p "$(dirname "$dst")"
        rm -f "$dst"
        cp -p "$src" "$dst"
      done < <(find "$B" -type f -print0 | sort -z)
    fi
    rm -rf "$G/screenshots"
    find "$G" -depth -type d -empty -delete 2>/dev/null || true
    setaspect false
    WINEPREFIX="$WINEPREFIX" "$WINECMD" reg add "$REG10" /v "EXE Path" /t REG_SZ /d 'C:\Program Files (x86)\Microsoft Games\Age of Empires' /f </dev/null >/dev/null 2>&1
    WINEPREFIX="$WINEPREFIX" "$WINESERVER_CMD" -k </dev/null >/dev/null 2>&1 || true
    echo "restored vanilla game files; maintas=false"
    ;;
  *)
    echo "usage: apply-upatch.sh install|remove [archive]"; exit 2 ;;
esac
grep -a '^maintas=' "$G/ddraw.ini" 2>/dev/null || true
md5sum "$G/EMPIRESX.EXE"