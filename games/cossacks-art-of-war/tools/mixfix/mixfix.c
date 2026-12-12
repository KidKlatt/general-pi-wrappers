/* mixfix: stands in for GSC's minmm.dll (kept beside it as minmmgsc.dll) so that Options does not
 * mute the music.
 *
 * While the Options screen is open the game opens and closes the Windows mixer thousands of times.
 * Wine gives every mixerOpen a new handle number, and after the first few hundred mixerGetLineInfo
 * refuses the numbers (768 of 16384 worked on the Pi 5). The game then reads a music volume of 0
 * and sets it. This opens the mixer once and hands out that handle again; every other function is
 * forwarded unchanged to the original DLL (mixfix.def).
 *
 * Build: i686-w64-mingw32-gcc -O2 -Wall -shared -nostdlib -o minmm.dll mixfix.c mixfix.def \
 *          -Wl,--enable-stdcall-fixup -Wl,-e,0 -lkernel32
 */
#include <windows.h>
#include <mmsystem.h>

typedef MMRESULT (WINAPI *open_fn)(LPHMIXER, UINT, DWORD_PTR, DWORD_PTR, DWORD);
typedef MMRESULT (WINAPI *close_fn)(HMIXER);

static HMIXER shared;

static FARPROC original(const char *name)
{
    HMODULE m = LoadLibraryA("minmmgsc.dll");
    return m ? GetProcAddress(m, name) : NULL;
}

MMRESULT WINAPI fix_mixerOpen(LPHMIXER out, UINT dev, DWORD_PTR cb, DWORD_PTR inst, DWORD flags)
{
    static open_fn real;
    MMRESULT r;

    if (!real && !(real = (open_fn)original("mixerOpen"))) return MMSYSERR_NODRIVER;
    /* Only the plain "device 0, no callback" open that the game uses is shared. */
    if (!out || dev || cb || flags) return real(out, dev, cb, inst, flags);
    if (!shared && (r = real(&shared, 0, 0, 0, 0)) != MMSYSERR_NOERROR) {
        shared = NULL;
        return r;
    }
    *out = shared;
    return MMSYSERR_NOERROR;
}

MMRESULT WINAPI fix_mixerClose(HMIXER mix)
{
    static close_fn real;

    if (shared && mix == shared) return MMSYSERR_NOERROR;
    if (!real && !(real = (close_fn)original("mixerClose"))) return MMSYSERR_NODRIVER;
    return real(mix);
}
