/*
 * d3d9nosync - a small d3d9.dll wrapper for Star Wars: Battlefront II (Classic, 2005). MIT.
 *
 * After every Present the game issues a D3DQUERYTYPE_EVENT query and calls GetData in a tight loop
 * until the GPU has finished the whole frame. On a Pi that takes more than half of each frame and
 * stops the game thread, WineD3D's render thread and the GPU from working at the same time.
 *
 * This wrapper forwards Direct3DCreate9 to Wine's own d3d9.dll and answers event queries "finished"
 * at once. Everything else goes straight to Wine. Wine still limits how many frames may be queued
 * (WINE_D3D_MAX_FRAME_LATENCY with this project's WineD3D build, 3 otherwise).
 *
 * It also merges the frame's scenes. The game calls EndScene/BeginScene several times per frame, and
 * WineD3D turns every EndScene into a glFlush. On a tile-based GPU that stores and reloads the whole
 * screen each time. EndScene is held back until Present (or Reset), so there is one scene per frame.
 *
 * Last, it holds back full clears of the back buffer until something needs them. The game clears it and
 * then switches to another target, or copies it, before drawing; each time the GPU gets a pass that only
 * loads, clears and stores the screen. The held clear is applied before the next draw that uses the same
 * target or depth buffer, and before any copy, read or Present that could see the difference.
 *
 * And it makes the game's semaphores cheap. The game guards its file reader with a semaphore used as a lock and
 * takes it about 30000 times a second while it loads a level. In Wine every wait and release is a round trip to
 * wineserver, and that was most of the loading time. The game's imports of the semaphore functions are pointed at
 * a counter in memory here; the real semaphore is only used when a thread has to sleep. The exe file is not changed.
 *
 * D3D9NOSYNC=0 turns everything off (plain pass-through), D3D9NOSYNC_SCENE=0 only the scene merging,
 * D3D9NOSYNC_CLEAR=0 only the held clears, D3D9NOSYNC_SEM=0 only the cheap semaphores.
 *
 * Build: i686-w64-mingw32-clang -O2 -shared -o d3d9.dll d3d9nosync.c d3d9.def (llvm-mingw; setup.sh does it)
 * Use:   put d3d9.dll next to BattlefrontII.exe, WINEDLLOVERRIDES=d3d9=n,b
 */
#define COBJMACROS
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <d3d9.h>

static HMODULE real;
static IDirect3D9 *(WINAPI *real_create9)(UINT);
static HRESULT (WINAPI *real_create_device)(IDirect3D9 *, UINT, D3DDEVTYPE, HWND, DWORD,
        D3DPRESENT_PARAMETERS *, IDirect3DDevice9 **);
static HRESULT (WINAPI *real_create_query)(IDirect3DDevice9 *, D3DQUERYTYPE, IDirect3DQuery9 **);
static HRESULT (WINAPI *real_get_data)(IDirect3DQuery9 *, void *, DWORD, DWORD);

static HRESULT (WINAPI *real_begin_scene)(IDirect3DDevice9 *);
static HRESULT (WINAPI *real_end_scene)(IDirect3DDevice9 *);
static HRESULT (WINAPI *real_present)(IDirect3DDevice9 *, const RECT *, const RECT *, HWND, const RGNDATA *);
static HRESULT (WINAPI *real_reset)(IDirect3DDevice9 *, D3DPRESENT_PARAMETERS *);
static BOOL end_pending; /* the game has ended its scene, Wine has not been told yet */

static void patch(void **slot, void *hook, void **orig)
{
    DWORD old;

    if (*slot == hook) return;
    if (!VirtualProtect(slot, sizeof(*slot), PAGE_READWRITE, &old)) return;
    *orig = *slot;
    *slot = hook;
    VirtualProtect(slot, sizeof(*slot), old, &old);
}

static HRESULT WINAPI hook_get_data(IDirect3DQuery9 *q, void *data, DWORD size, DWORD flags)
{
    if (IDirect3DQuery9_GetType(q) != D3DQUERYTYPE_EVENT)
        return real_get_data(q, data, size, flags);
    if (data && size)
    {
        BOOL done = TRUE;

        ZeroMemory(data, size);
        CopyMemory(data, &done, size < sizeof(done) ? size : sizeof(done));
    }
    return S_OK;
}

static HRESULT WINAPI hook_create_query(IDirect3DDevice9 *dev, D3DQUERYTYPE type, IDirect3DQuery9 **out)
{
    HRESULT hr = real_create_query(dev, type, out);

    if (SUCCEEDED(hr) && out && *out)
        patch((void **)&(*out)->lpVtbl->GetData, hook_get_data, (void **)&real_get_data);
    return hr;
}

static HRESULT WINAPI hook_begin_scene(IDirect3DDevice9 *dev)
{
    if (end_pending)
    {
        end_pending = FALSE;
        return D3D_OK;
    }
    return real_begin_scene(dev);
}

static HRESULT WINAPI hook_end_scene(IDirect3DDevice9 *dev)
{
    if (end_pending) return D3DERR_INVALIDCALL;
    end_pending = TRUE;
    return D3D_OK;
}

/* ---- held clears ---- */
typedef IDirect3DDevice9 DEV;
typedef IDirect3DSurface9 SURF;
static HRESULT (WINAPI *real_clear)(DEV *, DWORD, const D3DRECT *, DWORD, D3DCOLOR, float, DWORD);
static HRESULT (WINAPI *real_set_rt)(DEV *, DWORD, SURF *);
static HRESULT (WINAPI *real_set_ds)(DEV *, SURF *);
static HRESULT (WINAPI *real_dp)(DEV *, D3DPRIMITIVETYPE, UINT, UINT);
static HRESULT (WINAPI *real_dip)(DEV *, D3DPRIMITIVETYPE, INT, UINT, UINT, UINT, UINT);
static HRESULT (WINAPI *real_dpup)(DEV *, D3DPRIMITIVETYPE, UINT, const void *, UINT);
static HRESULT (WINAPI *real_dipup)(DEV *, D3DPRIMITIVETYPE, UINT, UINT, UINT, const void *, D3DFORMAT,
        const void *, UINT);
static HRESULT (WINAPI *real_stretch)(DEV *, SURF *, const RECT *, SURF *, const RECT *, D3DTEXTUREFILTERTYPE);
static HRESULT (WINAPI *real_rtdata)(DEV *, SURF *, SURF *);
static HRESULT (WINAPI *real_update)(DEV *, SURF *, const RECT *, SURF *, const POINT *);
static HRESULT (WINAPI *real_fill)(DEV *, SURF *, const RECT *, D3DCOLOR);

static struct { DWORD flags, stencil; D3DCOLOR color; float z; SURF *rt, *ds; D3DVIEWPORT9 vp; } held;
static SURF *cur_rt, *cur_ds; /* only compared, never dereferenced; valid while a clear is held */

static void current_targets(DEV *dev)
{
    cur_rt = cur_ds = NULL;
    if (SUCCEEDED(IDirect3DDevice9_GetRenderTarget(dev, 0, &cur_rt)) && cur_rt) IDirect3DSurface9_Release(cur_rt);
    if (SUCCEEDED(IDirect3DDevice9_GetDepthStencilSurface(dev, &cur_ds)) && cur_ds) IDirect3DSurface9_Release(cur_ds);
}

static void apply_held(DEV *dev)
{
    DWORD flags = held.flags, scissor = 0;
    SURF *rt = cur_rt, *ds = cur_ds;
    D3DVIEWPORT9 vp;
    RECT sr;

    if (!flags) return;
    held.flags = 0;
    IDirect3DDevice9_GetViewport(dev, &vp);
    IDirect3DDevice9_GetScissorRect(dev, &sr);
    IDirect3DDevice9_GetRenderState(dev, D3DRS_SCISSORTESTENABLE, &scissor);
    if (rt != held.rt) real_set_rt(dev, 0, held.rt);
    if (ds != held.ds) real_set_ds(dev, held.ds);
    if (scissor) IDirect3DDevice9_SetRenderState(dev, D3DRS_SCISSORTESTENABLE, FALSE);
    IDirect3DDevice9_SetViewport(dev, &held.vp);
    real_clear(dev, 0, NULL, flags, held.color, held.z, held.stencil);
    if (scissor) IDirect3DDevice9_SetRenderState(dev, D3DRS_SCISSORTESTENABLE, scissor);
    if (ds != held.ds) real_set_ds(dev, ds);
    if (rt != held.rt) real_set_rt(dev, 0, rt);
    IDirect3DDevice9_SetViewport(dev, &vp);
    IDirect3DDevice9_SetScissorRect(dev, &sr);
}

static HRESULT WINAPI hook_clear(DEV *dev, DWORD n, const D3DRECT *rects, DWORD flags, D3DCOLOR color,
        float z, DWORD stencil)
{
    SURF *bb = NULL;
    D3DSURFACE_DESC desc;
    D3DVIEWPORT9 vp;
    DWORD scissor = 0;
    BOOL ok;

    current_targets(dev);
    ok = !n && SUCCEEDED(IDirect3DDevice9_GetBackBuffer(dev, 0, 0, D3DBACKBUFFER_TYPE_MONO, &bb)) && bb;
    if (ok)
    {
        IDirect3DSurface9_GetDesc(bb, &desc);
        IDirect3DDevice9_GetViewport(dev, &vp);
        IDirect3DDevice9_GetRenderState(dev, D3DRS_SCISSORTESTENABLE, &scissor);
        ok = bb == cur_rt && cur_ds && !scissor && !vp.X && !vp.Y
                && vp.Width == desc.Width && vp.Height == desc.Height;
        IDirect3DSurface9_Release(bb);
    }
    if (!ok)
    {
        if (held.flags && (cur_rt == held.rt || cur_ds == held.ds)) apply_held(dev);
        return real_clear(dev, n, rects, flags, color, z, stencil);
    }
    if (held.flags && (held.rt != cur_rt || held.ds != cur_ds)) apply_held(dev);
    held.rt = cur_rt;
    held.ds = cur_ds;
    held.vp = vp;
    if (flags & D3DCLEAR_TARGET) held.color = color;
    if (flags & D3DCLEAR_ZBUFFER) held.z = z;
    if (flags & D3DCLEAR_STENCIL) held.stencil = stencil;
    held.flags |= flags;
    return D3D_OK;
}

#define BEFORE_DRAW(dev) do { if (held.flags && (cur_rt == held.rt || cur_ds == held.ds)) apply_held(dev); } while (0)

static HRESULT WINAPI hook_set_rt(DEV *dev, DWORD i, SURF *s)
{
    HRESULT hr = real_set_rt(dev, i, s);
    if (!i && SUCCEEDED(hr)) cur_rt = s;
    return hr;
}
static HRESULT WINAPI hook_set_ds(DEV *dev, SURF *s)
{
    HRESULT hr = real_set_ds(dev, s);
    if (SUCCEEDED(hr)) cur_ds = s;
    return hr;
}
static HRESULT WINAPI hook_dp(DEV *d, D3DPRIMITIVETYPE t, UINT a, UINT b)
{
    BEFORE_DRAW(d);
    return real_dp(d, t, a, b);
}
static HRESULT WINAPI hook_dip(DEV *d, D3DPRIMITIVETYPE t, INT a, UINT b, UINT c, UINT e, UINT f)
{
    BEFORE_DRAW(d);
    return real_dip(d, t, a, b, c, e, f);
}
static HRESULT WINAPI hook_dpup(DEV *d, D3DPRIMITIVETYPE t, UINT a, const void *b, UINT c)
{
    BEFORE_DRAW(d);
    return real_dpup(d, t, a, b, c);
}
static HRESULT WINAPI hook_dipup(DEV *d, D3DPRIMITIVETYPE t, UINT a, UINT b, UINT c, const void *e, D3DFORMAT f,
        const void *g, UINT h)
{
    BEFORE_DRAW(d);
    return real_dipup(d, t, a, b, c, e, f, g, h);
}
static HRESULT WINAPI hook_stretch(DEV *d, SURF *src, const RECT *sr, SURF *dst, const RECT *dr,
        D3DTEXTUREFILTERTYPE f)
{
    if (((held.flags & D3DCLEAR_TARGET) && (src == held.rt || dst == held.rt))
            || (held.flags && (src == held.ds || dst == held.ds))) apply_held(d);
    return real_stretch(d, src, sr, dst, dr, f);
}
static HRESULT WINAPI hook_rtdata(DEV *d, SURF *a, SURF *b)
{
    apply_held(d);
    return real_rtdata(d, a, b);
}
static HRESULT WINAPI hook_update(DEV *d, SURF *a, const RECT *b, SURF *c, const POINT *e)
{
    apply_held(d);
    return real_update(d, a, b, c, e);
}
static HRESULT WINAPI hook_fill(DEV *d, SURF *a, const RECT *b, D3DCOLOR c)
{
    apply_held(d);
    return real_fill(d, a, b, c);
}

static void finish_scene(IDirect3DDevice9 *dev)
{
    if (!end_pending) return;
    end_pending = FALSE;
    real_end_scene(dev);
}

static HRESULT WINAPI hook_present(IDirect3DDevice9 *dev, const RECT *src, const RECT *dst, HWND win,
        const RGNDATA *dirty)
{
    apply_held(dev);
    finish_scene(dev);
    return real_present(dev, src, dst, win, dirty);
}

static HRESULT WINAPI hook_reset(IDirect3DDevice9 *dev, D3DPRESENT_PARAMETERS *pp)
{
    apply_held(dev);
    finish_scene(dev);
    return real_reset(dev, pp);
}

static HRESULT WINAPI hook_create_device(IDirect3D9 *d3d, UINT adapter, D3DDEVTYPE type, HWND focus,
        DWORD flags, D3DPRESENT_PARAMETERS *pp, IDirect3DDevice9 **out)
{
    HRESULT hr = real_create_device(d3d, adapter, type, focus, flags, pp, out);

    if (SUCCEEDED(hr) && out && *out)
    {
        IDirect3DDevice9Vtbl *v = (*out)->lpVtbl;
        char e[4];

        patch((void **)&v->CreateQuery, hook_create_query, (void **)&real_create_query);
        if (!(GetEnvironmentVariableA("D3D9NOSYNC_SCENE", e, sizeof(e)) == 1 && e[0] == '0'))
        {
            end_pending = FALSE;
            patch((void **)&v->Present, hook_present, (void **)&real_present);
            patch((void **)&v->Reset, hook_reset, (void **)&real_reset);
            patch((void **)&v->BeginScene, hook_begin_scene, (void **)&real_begin_scene);
            patch((void **)&v->EndScene, hook_end_scene, (void **)&real_end_scene);
            if (!(GetEnvironmentVariableA("D3D9NOSYNC_CLEAR", e, sizeof(e)) == 1 && e[0] == '0'))
            {
                held.flags = 0;
                patch((void **)&v->SetRenderTarget, hook_set_rt, (void **)&real_set_rt);
                patch((void **)&v->SetDepthStencilSurface, hook_set_ds, (void **)&real_set_ds);
                patch((void **)&v->DrawPrimitive, hook_dp, (void **)&real_dp);
                patch((void **)&v->DrawIndexedPrimitive, hook_dip, (void **)&real_dip);
                patch((void **)&v->DrawPrimitiveUP, hook_dpup, (void **)&real_dpup);
                patch((void **)&v->DrawIndexedPrimitiveUP, hook_dipup, (void **)&real_dipup);
                patch((void **)&v->StretchRect, hook_stretch, (void **)&real_stretch);
                patch((void **)&v->GetRenderTargetData, hook_rtdata, (void **)&real_rtdata);
                patch((void **)&v->UpdateSurface, hook_update, (void **)&real_update);
                patch((void **)&v->ColorFill, hook_fill, (void **)&real_fill);
                patch((void **)&v->Clear, hook_clear, (void **)&real_clear);
            }
        }
    }
    return hr;
}

/* ---- cheap semaphores ---- */
/* count < 0: that many threads sleep (or are about to) on the real semaphore, which only carries wake-ups. */
#define SEM_SLOTS 16384
static struct sem { volatile LONG count, max; } sems[SEM_SLOTS]; /* by handle value / 4; max 0: not ours */

static HANDLE (WINAPI *real_create_sem)(SECURITY_ATTRIBUTES *, LONG, LONG, const char *);
static BOOL (WINAPI *real_release_sem)(HANDLE, LONG, LONG *);
static DWORD (WINAPI *real_wait)(HANDLE, DWORD);
static BOOL (WINAPI *real_close)(HANDLE);

static struct sem *sem_of(HANDLE h)
{
    ULONG_PTR i = (ULONG_PTR)h >> 2;

    return i < SEM_SLOTS && !((ULONG_PTR)h & 3) && sems[i].max ? &sems[i] : NULL;
}

static HANDLE WINAPI hook_create_sem(SECURITY_ATTRIBUTES *sa, LONG initial, LONG max, const char *name)
{
    ULONG_PTR i;
    HANDLE h;

    if (name || sa || max <= 0 || initial < 0 || initial > max) return real_create_sem(sa, initial, max, name);
    if (!(h = real_create_sem(NULL, 0, 0x7fffffff, NULL))) return NULL;
    i = (ULONG_PTR)h >> 2;
    if (i >= SEM_SLOTS)
    {
        real_close(h);
        return real_create_sem(sa, initial, max, name);
    }
    sems[i].count = initial;
    InterlockedExchange(&sems[i].max, max);
    return h;
}

static DWORD WINAPI hook_wait(HANDLE h, DWORD timeout)
{
    struct sem *s = sem_of(h);
    LONG c;
    DWORD ret;

    if (!s) return real_wait(h, timeout);
    if (!timeout)
    {
        while ((c = s->count) > 0)
            if (InterlockedCompareExchange(&s->count, c - 1, c) == c) return WAIT_OBJECT_0;
        return WAIT_TIMEOUT;
    }
    if (InterlockedDecrement(&s->count) >= 0) return WAIT_OBJECT_0;
    if ((ret = real_wait(h, timeout)) != WAIT_TIMEOUT) return ret;
    /* Timed out: leave the queue, unless a release has already counted this thread as woken. */
    while ((c = s->count) < 0)
        if (InterlockedCompareExchange(&s->count, c + 1, c) == c) return WAIT_TIMEOUT;
    return real_wait(h, INFINITE);
}

static BOOL WINAPI hook_release_sem(HANDLE h, LONG n, LONG *prev)
{
    struct sem *s = sem_of(h);
    LONG c, have;

    if (!s) return real_release_sem(h, n, prev);
    if (n <= 0)
    {
        SetLastError(ERROR_INVALID_PARAMETER);
        return FALSE;
    }
    do
    {
        c = s->count;
        have = c > 0 ? c : 0;
        if (n > s->max - have)
        {
            SetLastError(ERROR_TOO_MANY_POSTS);
            return FALSE;
        }
    } while (InterlockedCompareExchange(&s->count, c + n, c) != c);
    if (prev) *prev = have;
    if (c < 0) real_release_sem(h, -c < n ? -c : n, NULL);
    return TRUE;
}

static BOOL WINAPI hook_close(HANDLE h)
{
    struct sem *s = sem_of(h);

    if (s) InterlockedExchange(&s->max, 0);
    return real_close(h);
}

/* Points the main program's imports at the functions above, in memory. All of them or none. */
static void hook_semaphores(void)
{
    static const struct { const char *name; void *hook; void **real; } want[] =
    {
        {"CreateSemaphoreA", hook_create_sem, (void **)&real_create_sem},
        {"ReleaseSemaphore", hook_release_sem, (void **)&real_release_sem},
        {"WaitForSingleObject", hook_wait, (void **)&real_wait},
        {"CloseHandle", hook_close, (void **)&real_close},
    };
    /* These would see the real semaphore, which no longer holds the count. */
    static const char *const other[] = {"CreateSemaphoreW", "OpenSemaphoreA", "OpenSemaphoreW", "DuplicateHandle",
            "WaitForMultipleObjects", "WaitForMultipleObjectsEx", "WaitForSingleObjectEx", "SignalObjectAndWait",
            "MsgWaitForMultipleObjects", "MsgWaitForMultipleObjectsEx", "RegisterWaitForSingleObject"};
    BYTE *base = (BYTE *)GetModuleHandleA(NULL);
    IMAGE_NT_HEADERS *nt = (IMAGE_NT_HEADERS *)(base + ((IMAGE_DOS_HEADER *)base)->e_lfanew);
    DWORD rva = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT].VirtualAddress;
    void **slot[ARRAYSIZE(want)] = {0};
    IMAGE_IMPORT_DESCRIPTOR *d;
    UINT i;

    if (!rva) return;
    for (d = (IMAGE_IMPORT_DESCRIPTOR *)(base + rva); d->Name; ++d)
    {
        IMAGE_THUNK_DATA *f = (IMAGE_THUNK_DATA *)(base + d->FirstThunk);
        IMAGE_THUNK_DATA *n = d->OriginalFirstThunk ? (IMAGE_THUNK_DATA *)(base + d->OriginalFirstThunk) : NULL;

        for (; n && n->u1.AddressOfData; ++n, ++f)
        {
            const char *name;

            if (IMAGE_SNAP_BY_ORDINAL(n->u1.Ordinal)) continue;
            name = (const char *)((IMAGE_IMPORT_BY_NAME *)(base + n->u1.AddressOfData))->Name;
            for (i = 0; i < ARRAYSIZE(other); ++i) if (!lstrcmpA(name, other[i])) return;
            for (i = 0; i < ARRAYSIZE(want); ++i) if (!lstrcmpA(name, want[i].name)) slot[i] = (void **)&f->u1.Function;
        }
    }
    for (i = 0; i < ARRAYSIZE(want); ++i) if (!slot[i]) return;
    for (i = 0; i < ARRAYSIZE(want); ++i) *want[i].real = *slot[i];
    for (i = 0; i < ARRAYSIZE(want); ++i) patch(slot[i], want[i].hook, want[i].real);
}

/* Runs before the game's own code, so no semaphore exists yet. */
BOOL WINAPI DllMain(HINSTANCE inst, DWORD reason, void *reserved)
{
    char a[4], b[4];

    if (reason != DLL_PROCESS_ATTACH) return TRUE;
    DisableThreadLibraryCalls(inst);
    if (!(GetEnvironmentVariableA("D3D9NOSYNC", a, sizeof(a)) == 1 && a[0] == '0')
            && !(GetEnvironmentVariableA("D3D9NOSYNC_SEM", b, sizeof(b)) == 1 && b[0] == '0'))
        hook_semaphores();
    return TRUE;
}

IDirect3D9 *WINAPI Direct3DCreate9(UINT sdk)
{
    IDirect3D9 *d3d;
    char path[MAX_PATH], v[4];

    if (!real)
    {
        UINT n = GetSystemDirectoryA(path, MAX_PATH - 12);

        if (!n) return NULL;
        lstrcpyA(path + n, "\\d3d9.dll");
        if (!(real = LoadLibraryA(path))) return NULL;
        real_create9 = (void *)GetProcAddress(real, "Direct3DCreate9");
    }
    if (!real_create9 || !(d3d = real_create9(sdk))) return NULL;
    if (!(GetEnvironmentVariableA("D3D9NOSYNC", v, sizeof(v)) == 1 && v[0] == '0'))
        patch((void **)&d3d->lpVtbl->CreateDevice, hook_create_device, (void **)&real_create_device);
    return d3d;
}
