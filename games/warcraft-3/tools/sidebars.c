/* sidebars: keep the unused left and right edges of the game's full-screen window black.
 *
 * Why: with Wine's EmulateModeset the game's 4:3 picture is scaled to the full screen height and
 * centred, but the game window's unpainted background (white) shows in the left side bar
 * (EXPERIMENTS.md 17, 55). This helper paints both bars of the game's own X window black while
 * the game runs: ten times a second for four seconds after a new game window appears (movie,
 * menu), then once every two seconds, so the painting itself costs the game nothing.
 *
 * It paints into the game's window instead of putting its own black windows on top (the first
 * version, EXPERIMENTS.md 56-57): extra windows are extra layers for the desktop compositor to
 * blend at full screen size, and half of the battle runs lost about 6 FPS with them.
 *
 *   sidebars <picture-aspect-w> <picture-aspect-h> <pid-to-follow> <window-class>
 *   e.g. sidebars 4 3 12345 war3.exe     exits when /proc/<pid> is gone
 * Only full-screen-sized top-level windows whose WM_CLASS name is <window-class> are painted.
 * Build: gcc -O2 -o sidebars sidebars.c -lX11
 */
#include <X11/Xlib.h>
#include <X11/Xutil.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static int xerr(Display *d, XErrorEvent *e) { (void)d; (void)e; return 0; } /* windows may vanish mid-query */

int main(int argc, char **argv)
{
    if (argc < 5) { fprintf(stderr, "usage: sidebars <aspect-w> <aspect-h> <pid> <window-class>\n"); return 2; }
    int aw = atoi(argv[1]), ah = atoi(argv[2]);
    char proc[64];
    snprintf(proc, sizeof proc, "/proc/%d", atoi(argv[3]));
    Display *d = XOpenDisplay(NULL);
    if (!d || aw <= 0 || ah <= 0) { fprintf(stderr, "sidebars: no display or bad aspect\n"); return 1; }
    XSetErrorHandler(xerr);
    int s = DefaultScreen(d), sw = DisplayWidth(d, s), sh = DisplayHeight(d, s);
    int bar = (sw - sh * aw / ah) / 2;
    if (bar <= 0) return 0;           /* picture fills the width: nothing to paint */
    Window last = 0;
    int tick = 0, burst = 0;
    while (access(proc, F_OK) == 0) {
        int paint = burst > 0 || tick % 20 == 0;   /* 100 ms ticks */
        Window root, parent, *kids = NULL;
        unsigned int n = 0, i;
        if (XQueryTree(d, DefaultRootWindow(d), &root, &parent, &kids, &n)) {
            for (i = 0; i < n; i++) {
                XWindowAttributes wa;
                XClassHint ch = { NULL, NULL };
                if (!XGetWindowAttributes(d, kids[i], &wa) || wa.map_state != IsViewable ||
                    wa.class != InputOutput || wa.width != sw || wa.height != sh)
                    continue;
                if (XGetClassHint(d, kids[i], &ch)) {
                    if (ch.res_name && !strcmp(ch.res_name, argv[4])) {
                        if (kids[i] != last) { last = kids[i]; burst = 40; paint = 1; }
                        if (!paint) { XFree(ch.res_name); if (ch.res_class) XFree(ch.res_class); continue; }
                        XGCValues gv;
                        gv.foreground = BlackPixel(d, s);
                        gv.subwindow_mode = IncludeInferiors;
                        GC gc = XCreateGC(d, kids[i], GCForeground | GCSubwindowMode, &gv);
                        XFillRectangle(d, kids[i], gc, 0, 0, bar, sh);
                        XFillRectangle(d, kids[i], gc, sw - bar, 0, bar, sh);
                        XFreeGC(d, gc);
                    }
                    if (ch.res_name) XFree(ch.res_name);
                    if (ch.res_class) XFree(ch.res_class);
                }
            }
            if (kids) XFree(kids);
        }
        XFlush(d);
        if (burst > 0) burst--;
        tick++;
        usleep(100000);
    }
    XCloseDisplay(d);
    return 0;
}
