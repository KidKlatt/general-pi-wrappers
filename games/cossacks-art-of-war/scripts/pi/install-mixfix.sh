#!/usr/bin/env bash
# install-mixfix.sh: build tools/mixfix and put it into the game copy as minmm.dll, so that opening
# Options no longer mutes the music (see tools/mixfix/mixfix.c). GSC's own minmm.dll, which plays
# the music, stays in use as minmmgsc.dll. Needs i686-w64-mingw32-gcc (gcc-mingw-w64-i686).
#   install-mixfix.sh            build and install
#   install-mixfix.sh --remove   restore the GSC minmm.dll
set -eu
HOME_DIR="${CAOW_HOME:-$HOME/caow}"
D="$HOME_DIR/game"; T="$HOME_DIR/tools/mixfix"
GSC_SHA=fe6fd4531adb06eb13fb951980c4bb79c37faeaabf5f4e0236bf8cb06d911449

if [ "${1:-}" = --remove ]; then
  if [ -f "$D/minmmgsc.dll" ]; then rm -f "$D/minmm.dll"; mv "$D/minmmgsc.dll" "$D/minmm.dll"; fi
  echo "game: GSC minmm.dll restored"; exit 0
fi

cd "$T"
i686-w64-mingw32-gcc -O2 -Wall -shared -nostdlib -o minmm.dll.new mixfix.c mixfix.def \
  -Wl,--enable-stdcall-fixup -Wl,-e,0 -lkernel32
mv -f minmm.dll.new minmm.dll
if [ ! -f "$D/minmmgsc.dll" ]; then
  echo "$GSC_SHA  $D/minmm.dll" | sha256sum -c --status - || { echo "unexpected $D/minmm.dll; not replaced"; exit 2; }
  mv "$D/minmm.dll" "$D/minmmgsc.dll"
fi
rm -f "$D/minmm.dll"; cp minmm.dll "$D/minmm.dll"
echo "game: mixfix installed as minmm.dll (GSC's is minmmgsc.dll)"
