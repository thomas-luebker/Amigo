/* iPadUAE-specific glue compiled into the core (gets the core's include
 * context without patching upstream). */

#include "sysconfig.h"
#include "sysdeps.h"
#include "options.h"
#include "statusline.h"
#include "inputdevice.h"
#include "savestate.h"
#include "keyboard.h"
#include "gui.h"
#include "disk.h"
#ifdef WITH_TABLETLIBRARY
#include "tabletlibrary.h"
#endif
#include <sys/stat.h>
#include <unistd.h>
#include <CoreFoundation/CoreFoundation.h>

/* iOS termination must be immediate: the desktop-style teardown
 * (do_leave_program → drawing_free etc.) waits unbounded on emulator
 * threads, and once real_main stops pumping the runloop the app can no
 * longer answer FrontBoard — after 5s iOS kills it with 0x8BADF00D.
 * There is no quit-to-desktop on iOS: any quit means the process is
 * going away. The autosave was already queued on willResignActive and
 * written file data survives _exit, so skip teardown entirely. */
extern "C" void ipaduae_fast_exit(const char *why)
{
    fprintf(stderr, "iPadUAE: fast exit (%s)\n", why ? why : "?");
    /* A clean quit is not a crash: clear the pending-config-change marker
     * so the next launch doesn't roll back a change that worked fine
     * (ConfigStore.riskyChangeKey — kept in sync by hand). */
    CFPreferencesSetAppValue(CFSTR("riskyConfigChangePending"), NULL,
                             kCFPreferencesCurrentApplication);
    CFPreferencesAppSynchronize(kCFPreferencesCurrentApplication);
    _exit(0);
}

/* Toggle 1:1 pointer sync (tablet/mousehack) at runtime — no reboot.
 * inputdevice_mh_abs() calls mousehack_enable() on every absolute event,
 * so the guest-side driver activates on the next touch after enabling. */
extern "C" void ipaduae_set_tablet_runtime(int on)
{
    const int mode = on ? TABLET_MOUSEHACK : TABLET_OFF;
    currprefs.input_tablet = mode;
    changed_prefs.input_tablet = mode;
}

/* Apple Pencil hover → absolute pointer (only meaningful in 1:1/tablet
 * mode; relative mode has no absolute pointer concept). Normalized [0,1]
 * window coordinates from the UIKit hover recognizer. */
extern bool unix_video_pointer_abs_normalized(float nx, float ny);
/* Window-normalized → picture-normalized, for the tablet feeds. */
extern bool unix_video_window_norm_to_picture(float *nx, float *ny);
/* Set by the touch layer while the Pencil tip is in contact. */
extern bool unix_input_pen_stroke_active;
extern "C" void ipaduae_pen_tablet(float nx, float ny, float pressure,
                                  int in_proximity, int buttons);

extern "C" void ipaduae_pointer_hover(float nx, float ny)
{
    if (currprefs.input_tablet != TABLET_OFF) {
        unix_video_pointer_abs_normalized(nx, ny);
    }
    /* A hovering Pencil is a tablet stylus in proximity with no tip
     * pressure — exactly what a paint program wants to track before the
     * stroke starts. Independent of 1:1 mode: a program reading
     * tablet.library does its own pointer positioning.
     *
     * Not while the tip is down, though. The hover recognizer keeps
     * firing during contact, and feeding its zero here made the guest
     * read pressure, 0, pressure, 0 — half the samples flat. Visible on
     * device as alternating rows; invisible to the self-test sweep,
     * which has no hover. */
    if (!unix_input_pen_stroke_active) {
        unix_video_window_norm_to_picture(&nx, &ny);
        ipaduae_pen_tablet(nx, ny, 0.0f, 1, 0);
    }
}

/* Save states: quick slots through the core's queued input-code path so
 * the actual save/restore executes at a safe vsync boundary on the
 * emulation thread. Slot 0 = autosave (state.uss), 1..9 = user slots
 * (state_N.uss). The unix port never seeds savestate_fname (the win32
 * GUI does that); set the base here on every call. */
extern "C" void ipaduae_state_op(int slot, int save)
{
    const char *home = getenv("HOME");
    if (!home) {
        return;
    }
    char dir[MAX_DPATH];
    snprintf(dir, sizeof dir, "%s/Documents/SaveStates", home);
    mkdir(dir, 0755);
    snprintf(savestate_fname, sizeof savestate_fname, "%s/state.uss", dir);
    if (slot < 0) slot = 0;
    if (slot > 9) slot = 9;
    inputdevice_add_inputcode(
        (save ? AKS_STATESAVEQUICK : AKS_STATERESTOREQUICK) + 2 * slot, 1, NULL);
}

/* Palm rejection: while the Apple Pencil hovers, finger touches are
 * ignored by the touch layer (they would left-click in 1:1 mode). */
extern bool unix_input_pen_hover_active;

extern "C" void ipaduae_set_pen_hover(int active)
{
    unix_input_pen_hover_active = active != 0;
}

/* Apple Pencil -> the guest's tablet.library.
 *
 * The UAE boot ROM offers the guest a tablet.library (vendor
 * tabletlibrary.cpp, built in via WINUAE_UNIX_WITH_TABLETLIBRARY); it is
 * the interface Deluxe Paint and friends open for pressure. Upstream
 * only ever fed it from the Windows wintab code, so on iOS it sat
 * installed and empty. This is the feed.
 *
 * Ranges. The tablet surface is logical: Intuition and any program
 * reading the tablet scale the reported position against the reported
 * range, so it only has to be finer than the Amiga screen. Pressure is
 * the number that matters — tabletlibrary.cpp encodes it as
 * (pressure << 15) into the signed 32-bit TABLETA_Pressure tag, so a
 * full-scale 0xFFFF fills the tag to 0x7FFF8000 as the Amiga side
 * expects. Feeding raw device units instead (what the Windows path
 * does, where a Wacom reports 0..1023) lands at 1.5% of full scale and
 * reads as "barely touching" — the likeliest reason upstream's own note
 * says dpaint5 "does not seem to do anything with pressure data".
 */
#define PEN_TABLET_RANGE   4095
#define PEN_TABLET_MAXPRES 65535
/* Lines per inch the range corresponds to, over roughly an iPad
 * drawing area — reported as TABLETA_ResolutionX/Y. */
#define PEN_TABLET_RES     400

/* The other consumer of the same samples: the virtual Wacom on the
 * serial port (wacom_serial.cpp), for programs like TVPaint that drive a
 * serial tablet themselves instead of opening tablet.library. Both can be
 * live at once — they are different ports, and a program uses one. */
extern "C" void wacom_serial_pen(float nx, float ny, float pressure,
                                 int in_proximity, int buttons);

extern "C" void ipaduae_pen_tablet(float nx, float ny, float pressure,
                                   int in_proximity, int buttons)
{
    wacom_serial_pen(nx, ny, pressure, in_proximity, buttons);
#ifdef WITH_TABLETLIBRARY
    if (!currprefs.tablet_library) {
        return;
    }
    if (nx < 0.0f) nx = 0.0f;
    if (nx > 1.0f) nx = 1.0f;
    if (ny < 0.0f) ny = 0.0f;
    if (ny > 1.0f) ny = 1.0f;
    if (pressure < 0.0f) pressure = 0.0f;
    if (pressure > 1.0f) pressure = 1.0f;

    const int x = (int)(nx * PEN_TABLET_RANGE + 0.5f);
    const int y = (int)(ny * PEN_TABLET_RANGE + 0.5f);
    const int p = (int)(pressure * PEN_TABLET_MAXPRES + 0.5f);

    /* Re-sent every sample rather than once: the library's statics are
     * re-initialised on every reset, and this costs four stores. */
    tabletlib_tablet_info(PEN_TABLET_RANGE, PEN_TABLET_RANGE, 0, 0, 0, 0,
                          PEN_TABLET_RES, PEN_TABLET_RES);
    tabletlib_tablet(x, y, 0, p, PEN_TABLET_MAXPRES,
                     (uae_u32)buttons, in_proximity, 0, 0, 0);
#else
    (void)nx; (void)ny; (void)pressure; (void)in_proximity; (void)buttons;
#endif
}

/* Mouse button injection for UIKit-side input (Apple Pencil squeeze /
 * double-tap → right mouse button). 0=left 1=right 2=middle. */
extern void unix_input_mouse_button(int button, bool pressed);

extern "C" void ipaduae_mouse_button(int button, int pressed)
{
    unix_input_mouse_button(button, pressed != 0);
}

/* External display (living-room mode): auto-attaches when a second screen
 * appears; this toggle lets the user opt out. */
extern void unix_video_set_external_display(bool enabled);

extern "C" void ipaduae_set_external_display(int on)
{
    unix_video_set_external_display(on != 0);
}

/* Live toggle for safe-area layout (applies on the next presented frame). */
extern bool unix_video_use_safe_area;

extern "C" void ipaduae_set_safe_area(int on)
{
    unix_video_use_safe_area = on != 0;
}

/* Game controller routing (Controller panel): port -1=off, 0=Amiga mouse
 * port, 1=Amiga joystick port; cd32 enables CD32-pad mode; autofire 0/1.
 * Applied immediately and re-applied automatically on connect/disconnect. */
extern void unix_input_set_controller(int port, int cd32, int autofire);
extern const char *unix_input_controller_name(void);

extern "C" void ipaduae_set_controller(int port, int cd32, int autofire)
{
    unix_input_set_controller(port, cd32, autofire);
}

extern "C" const char *ipaduae_controller_name(void)
{
    return unix_input_controller_name();
}

/* Keyboard-layout-B joystick (cursor keys + right Ctrl on the joystick
 * port): on while the virtual joystick overlay is shown, off otherwise
 * so cursor keys type as cursor keys. */
extern void unix_input_set_kbd_joystick(int on);

extern "C" void ipaduae_set_kbd_joystick(int on)
{
    unix_input_set_kbd_joystick(on);
}

extern void unix_video_set_picture_insets(float bottom, float right);

extern "C" void ipaduae_set_picture_insets(float bottom, float right)
{
    unix_video_set_picture_insets(bottom, right);
}

extern void unix_video_set_corner_radii(float tl, float tr, float bl, float br);

extern "C" void ipaduae_set_corner_radii(float tl, float tr, float bl, float br)
{
    unix_video_set_corner_radii(tl, tr, bl, br);
}

/* Picture: 0 stretch, 1 fit (letterbox), 2 fill (crop). */
extern int unix_video_picture_mode;
extern void unix_video_animate_picture_mode(void);

extern "C" void ipaduae_set_picture_mode(int mode, int animated)
{
    write_log(_T("iPadUAE picture mode: %d\n"), mode);
    if (animated) {
        unix_video_animate_picture_mode();
    }
    unix_video_picture_mode = mode;
}

/* Hold the emulation while the "Image from Amiga Imager" dialog decides
 * what boots. The paused vsync loop keeps pumping events, so UIKit stays
 * live. Before real_main only the flag can be set (no prefs yet); that
 * keeps the CPU from ever starting the previous setup on a cold launch
 * through amigo://import. */
extern int pause_emulation;
extern void pausemode(int mode);
static bool s_core_running = false;

extern "C" void ipaduae_set_paused(int on)
{
    write_log(_T("iPadUAE pause: %d\n"), on);
    if (s_core_running) {
        pausemode(on ? 1 : 0);
    } else {
        pause_emulation = on ? 1 : 0;
    }
}

extern "C" void ipaduae_mark_core_running(void)
{
    s_core_running = true;
}

/* Live toggle for the on-screen LED status line. */
extern "C" void ipaduae_set_leds(int on)
{
    const int mask = on ? STATUSLINE_CHIPSET : 0;
    currprefs.leds_on_screen = mask;
    changed_prefs.leds_on_screen = mask;
}

/* Live toggle for host-accelerated RTG blits. Off = uaegfx software
 * fallback (correct in >8-bit modes where accel is incomplete). */
extern bool unix_rtg_accel_enabled;

extern "C" void ipaduae_set_rtg_accel(int on)
{
    unix_rtg_accel_enabled = on != 0;
}

/* Present vsync — off decouples emulation throughput from the display
 * refresh (the emulation thread no longer blocks on vblank). */
extern bool unix_video_vsync;
extern void unix_video_apply_vsync(void);

extern "C" void ipaduae_set_vsync(int on)
{
    unix_video_vsync = on != 0;
    unix_video_apply_vsync();
}

/* CRT look. The SDL renderer already composites a scanline overlay from
 * the filter prefs (render_scanline_overlay in video_sdl.cpp), which is
 * read fresh out of currprefs every frame — so this is a live toggle
 * with no restart and no shader pipeline.
 *
 * level 0 = off, 1..3 = increasing strength. The renderer spaces the
 * lines by the Amiga's own (render_amiga_scanlines); the ratio below is
 * only what WinUAE's own overlay would use. */
extern "C" void ipaduae_set_crt(int level)
{
    if (level < 0) level = 0;
    if (level > 3) level = 3;
    static const int opacity[4] = { 0, 25, 45, 70 };
    for (int i = 0; i < MAX_FILTERDATA; i++) {
        struct gfx_filterdata *gf = &currprefs.gf[i];
        struct gfx_filterdata *cgf = &changed_prefs.gf[i];
        gf->gfx_filter_scanlines = cgf->gfx_filter_scanlines = opacity[level];
        /* Shaded lines are drawn black; "level" here is the brightness of
         * the shade itself, kept at 0 so the darkening is pure. */
        gf->gfx_filter_scanlinelevel = cgf->gfx_filter_scanlinelevel = 0;
        gf->gfx_filter_scanlineratio = cgf->gfx_filter_scanlineratio = (1 << 4) | 1;
        gf->gfx_filter_scanlineoffset = cgf->gfx_filter_scanlineoffset = 0;
        /* Deliberately does NOT touch gfx_filter_bilinear. It is a
         * separate rendering preference that also governs the RTG and
         * interlace contexts, and driving it from a CRT setting meant
         * every launch silently overwrote it for all three. */
    }
}

/* Floppy drive activity, polled by the app for haptics. Bit N = DFN
 * busy. gui_ledstate is maintained by gui_led() on the emulation thread;
 * a torn read is harmless here (worst case a tick is one poll late). */
extern "C" int ipaduae_floppy_led_mask(void)
{
    unsigned int mask = 0;
    for (int i = 0; i < 4; i++) {
        if (gui_ledstate & (1u << (LED_DF0 + i))) {
            mask |= 1u << i;
        }
    }
    return (int)mask;
}

/* Number of emulated floppy drives (1..4). Drives beyond the count are
 * set to DRV_NONE so they vanish from the Amiga's device list. Applied
 * through changed_prefs, so it takes effect on the next config check
 * without a restart. */
extern "C" void ipaduae_set_floppy_drives(int count)
{
    if (count < 1) count = 1;
    if (count > 4) count = 4;
    for (int i = 0; i < 4; i++) {
        const int type = (i < count) ? DRV_35_DD : DRV_NONE;
        changed_prefs.floppyslots[i].dfxtype = type;
    }
    set_config_changed();
}

extern "C" int ipaduae_floppy_drives(void)
{
    int count = 0;
    for (int i = 0; i < 4; i++) {
        if (currprefs.floppyslots[i].dfxtype != DRV_NONE) {
            count = i + 1;
        }
    }
    return count < 1 ? 1 : count;
}

/* Clipboard sharing between iOS and the Amiga.
 *
 * WinUAE's clipboard machinery is complete and already compiled in: the
 * Amiga side hooks clipboard.device through the filesys uae-boot handler,
 * and od-unix/clipboard.cpp does the IFF FTXT/ILBM conversion. It is
 * gated behind currprefs.clipboard_sharing, which defaults off.
 *
 * The two directions are deliberately asymmetric, because iOS treats them
 * differently:
 *
 *   Amiga -> iOS   automatic. Writing to UIPasteboard raises no banner
 *                  and needs no consent, so a copy in Workbench simply
 *                  lands on the iOS clipboard.
 *   iOS -> Amiga   explicit only. Reading UIPasteboard without user
 *                  intent raises the "Amigo pasted from <app>" banner, so
 *                  the poll is compiled out on iOS (clipboard.cpp) and
 *                  the app pushes text in from a SwiftUI PasteButton
 *                  instead — the tap is the consent, and no code here
 *                  ever reads the pasteboard. */
extern void unix_clipboard_push_host_text(const char *text);
extern int unix_clipboard_ready(void);

extern "C" void ipaduae_set_clipboard_sharing(int on)
{
    currprefs.clipboard_sharing = changed_prefs.clipboard_sharing = on != 0;
}

extern "C" int ipaduae_clipboard_sharing(void)
{
    return currprefs.clipboard_sharing ? 1 : 0;
}

extern "C" void ipaduae_clipboard_push_text(const char *text)
{
    unix_clipboard_push_host_text(text);
}

/* Paste as keystrokes. Works in any program, including everything that
 * never supported clipboard.device, and needs no Amiga-side clipboard
 * task — so it works even with sharing switched off. */
extern void unix_clipboard_type_host_text(const char *text);

extern "C" void ipaduae_clipboard_type_text(const char *text)
{
    unix_clipboard_type_host_text(text);
}

/* False until the Amiga side has started its clipboard task — lets the UI
 * explain itself instead of dropping a paste on the floor. */
extern "C" int ipaduae_clipboard_ready(void)
{
    return unix_clipboard_ready();
}

/* Whether the guest-side mousehack driver is actually servicing absolute
 * positioning. It needs Kickstart 2.0+, so on a 1.3 setup this stays 0
 * and the touch path silently falls back to relative drag-and-hold — the
 * menu claimed "1:1 Mouse: On" regardless, which is what the EAB report
 * described as "1:1 touch doesn't seem to work".
 *
 * Reads 0 for a moment after enabling on a capable Kickstart too: the
 * guest driver activates on the first absolute event, so the UI must say
 * "not active yet" rather than "unsupported". */
extern int mousehack_alive(void);

extern "C" int ipaduae_mousehack_alive(void)
{
    return mousehack_alive() ? 1 : 0;
}

/* File-backed log, because `devicectl --console` cannot be trusted.
 *
 * Three times on 2026-08-19 a console session went silent while the
 * process stayed alive and the app kept running — capture died, the log
 * simply stopped growing, and an empty log is indistinguishable from a
 * quiet system. That cost one wrong conclusion (the clipboard change hook
 * declared dead) and two void test rounds.
 *
 * write_log() already mirrors to `debugfile` when it is set, so pointing
 * that at a file under Documents gives a record that survives console
 * drops, app termination and reinstalls, and can be pulled off the device
 * with `devicectl device copy from`. always_flush_log makes it durable
 * across a kill, which matters precisely when investigating a crash. */
extern FILE *debugfile;
extern int always_flush_log;

/* Crash record in amigo-log.txt.
 *
 * A TestFlight crash on the Duo (0.8.2, "tapping the disk button") came
 * with no crash log at all: iOS never uploaded one. So the app writes its
 * own: signal, fault address and a backtrace, straight to the log file
 * (async-signal-safe calls only), then puts the default action back and
 * re-raises, so the crash and Apple's report proceed exactly as before.
 * The main image's load address is logged at start; with the archive's
 * dSYM, `atos -o <dSYM> -l <base> <addr>` turns the frames into lines. */
#include <execinfo.h>
#include <signal.h>
#include <mach-o/dyld.h>

static int s_crash_fd = -1;
static const int s_crash_signals[] = { SIGSEGV, SIGBUS, SIGILL, SIGFPE, SIGABRT, SIGTRAP };

static void crash_write(const char *text)
{
    if (s_crash_fd >= 0) {
        write(s_crash_fd, text, strlen(text));
    }
}

static void crash_write_hex(uintptr_t v)
{
    char buf[2 + 16 + 1];
    buf[0] = '0';
    buf[1] = 'x';
    for (int i = 0; i < 16; i++) {
        buf[2 + i] = "0123456789abcdef"[(v >> ((15 - i) * 4)) & 0xf];
    }
    buf[18] = 0;
    crash_write(buf);
}

static void crash_handler(int sig, siginfo_t *info, void *)
{
    char num[4] = { (char)('0' + (sig / 10) % 10), (char)('0' + sig % 10), 0, 0 };
    crash_write("\niPadUAE CRASH: signal ");
    crash_write(num);
    crash_write(" fault ");
    crash_write_hex(info ? (uintptr_t)info->si_addr : 0);
    crash_write(" image ");
    crash_write_hex((uintptr_t)_dyld_get_image_header(0));
    crash_write("\n");
    void *frames[64];
    const int n = backtrace(frames, 64);
    if (s_crash_fd >= 0) {
        backtrace_symbols_fd(frames, n, s_crash_fd);
    }
    crash_write("iPadUAE CRASH: end\n");
    signal(sig, SIG_DFL);
    raise(sig);
}

static void install_crash_record(int fd)
{
    s_crash_fd = fd;
    static char altstack[64 * 1024];
    stack_t ss = {};
    ss.ss_sp = altstack;
    ss.ss_size = sizeof altstack;
    sigaltstack(&ss, NULL);
    struct sigaction sa = {};
    sa.sa_sigaction = crash_handler;
    sa.sa_flags = SA_SIGINFO | SA_ONSTACK;
    sigemptyset(&sa.sa_mask);
    for (int sig : s_crash_signals) {
        sigaction(sig, &sa, NULL);
    }
}

/* Breadcrumbs from the Swift side (overlay actions), so the last lines
 * before a crash say what the user was doing. */
extern "C" void ipaduae_log_event(const char *text)
{
    if (text) {
        write_log(_T("iPadUAE ui: %s\n"), text);
    }
}

extern "C" void ipaduae_open_debug_log(const char *path)
{
    if (debugfile || !path) {
        return;
    }
    /* Rotate rather than truncate. Opening "w" destroyed the previous
     * session's log on every launch — which is precisely the log you want
     * after a crash or hang, and the restart that follows wipes it. The
     * previous run is kept alongside as amigo-log.prev.txt, so exactly one
     * generation survives without unbounded growth. */
    char prev[1024];
    snprintf(prev, sizeof prev, "%s", path);
    char *dot = strrchr(prev, '.');
    if (dot) {
        snprintf(dot, sizeof prev - (dot - prev), ".prev.txt");
    } else {
        strncat(prev, ".prev.txt", sizeof prev - strlen(prev) - 1);
    }
    rename(path, prev);

    debugfile = fopen(path, "w");
    if (debugfile) {
        always_flush_log = 1;
        fprintf(debugfile, "iPadUAE: file log opened at %s\n", path);
        fprintf(debugfile, "iPadUAE: previous session kept at %s\n", prev);
        fprintf(debugfile, "iPadUAE: image base %p\n", (const void *)_dyld_get_image_header(0));
        fflush(debugfile);
        install_crash_record(fileno(debugfile));
    }
}

/* Hang watchdog.
 *
 * When the emulation wedges, the SDL main thread wedges with it — so a
 * timer on the main thread can never report the hang. This runs on its
 * own thread, watches vpos for movement, and when the beam stops moving
 * dumps the state Toni asked about (STOP + interrupt mask, ERSY without
 * genlock, BEAMCON0, and whether anything is advancing at all).
 *
 * Sampled twice a second apart: if vpos differs between the two dumps the
 * machine is spinning, if it is identical it is genuinely blocked. That
 * distinction is the one thing the logs so far could not settle. */
#include <pthread.h>

extern "C" int ipaduae_get_vpos(void);
extern "C" void ipaduae_log_hang_state(const char *tag);

static void *ipaduae_hang_watchdog(void *)
{
    int last = -1, stalls = 0;
    bool reported = false;
    /* Prove the instrument works on every boot. A watchdog that silently
     * fails is worse than none: it turns "we captured nothing" into what
     * looks like "nothing happened". One line at startup shows the thread
     * runs and the symbols read sane values. */
    sleep(20);
    ipaduae_log_hang_state("boot");
    for (;;) {
        sleep(3);
        const int now = ipaduae_get_vpos();
        if (now == last) {
            stalls++;
            /* ~6s of a motionless beam is a hang, not a slow frame. */
            if (stalls >= 2 && !reported) {
                reported = true;
                ipaduae_log_hang_state("stall");
                sleep(1);
                ipaduae_log_hang_state("stall+1s");
            }
        } else {
            stalls = 0;
            reported = false;
        }
        last = now;
    }
    return NULL;
}

extern "C" void ipaduae_start_hang_watchdog(void)
{
    static bool started;
    if (started) {
        return;
    }
    started = true;
    pthread_t t;
    if (pthread_create(&t, NULL, ipaduae_hang_watchdog, NULL) == 0) {
        pthread_detach(t);
    }
}

/* Floppy drive speed — the targeted answer to "ADF loading is slow",
 * and a far better fit than warp was.
 *
 * Warp uncapped the whole machine: it paused sound and set
 * gfx_framerate=10, so the display drew one frame in ten and everything
 * FELT slower even though emulation ran faster. This touches only the
 * emulated drive timing. Sound keeps playing, the display keeps drawing,
 * and the disk simply loads faster.
 *
 * Scale (disk.cpp get_floppy_speed): 100 = real hardware timing, higher
 * = proportionally faster, and 0 = turbo, where the DMA completes
 * instantly. Values 1..10 are treated as 100 by the core.
 *
 * Turbo is ignored for non-standard ADFs — disk.cpp declines it if a
 * selected drive holds an image with custom track timing, which is most
 * copy-protected originals. Those fall back to normal speed on their own.
 *
 * Applied through changed_prefs: DISK_check_change() copies it every
 * vsync, so this takes effect live with no restart. */
extern "C" void ipaduae_set_floppy_speed(int speed)
{
    if (speed < 0) speed = 0;
    if (speed > 800) speed = 800;
    changed_prefs.floppy_speed = speed;
}

extern "C" int ipaduae_floppy_speed(void)
{
    return currprefs.floppy_speed;
}

/* What is actually in a drive, read from the core.
 *
 * The disk panel used to read `floppyN` out of the config file to decide
 * whether to offer an Eject row — but ipaduae_insert_floppy() calls
 * disk_insert() straight into the core and never touches the config. So
 * after inserting from the panel the config still said "empty" and the
 * Eject row never appeared. currprefs.floppyslots[] is the truth.
 *
 * Returns NULL for an empty drive. */
extern "C" const char *ipaduae_floppy_name(int drive)
{
    if (drive < 0 || drive > 3) {
        return NULL;
    }
    const char *df = currprefs.floppyslots[drive].df;
    return (df && df[0]) ? df : NULL;
}

/* CPU speed step, applied live: newcpu.cpp picks up changed m68k_speed /
 * m68k_speed_throttle at the next config check and recomputes the cycle
 * multiplier, no restart. Used by the Low Power Mode override, which must
 * never reach the config file. The machine's own step is written to the
 * config by ConfigStore (cpu_speed + cpu_throttle) and applies on restart.
 *   0 = Original  cpu_speed=real
 *   1 = 2x        cpu_speed=real, cpu_throttle=1000: each instruction costs
 *                 half the chip cycles, paced to real time like Original.
 *                 Exact 2x on every 020+ CPU; 3x is not reachable because
 *                 update_68k_cycles() rounds the multiplier to steps of 128
 *                 (docs/BACKLOG.md, Power modes).
 *   2 = Maximum   cpu_speed=max
 * A 68000 runs cycle-exact, where WinUAE ignores both keys. */
extern "C" void ipaduae_set_cpu_speed_step(int step)
{
    changed_prefs.m68k_speed = step == 2 ? -1 : 0;
    changed_prefs.m68k_speed_throttle = step == 1 ? 1000.0f : 0.0f;
    set_config_changed();
    write_log(_T("iPadUAE speed: live step %d (cpu_speed %s, throttle %.0f)\n"), step,
              step == 2 ? "max" : "real", changed_prefs.m68k_speed_throttle);
}

extern "C" int ipaduae_cpu_speed_step(void)
{
    if (currprefs.m68k_speed < 0) {
        return 2;
    }
    return currprefs.m68k_speed_throttle >= 500.0f ? 1 : 0;
}
