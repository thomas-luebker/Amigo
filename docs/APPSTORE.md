# App Store Listing — Amigo — Amiga Emulator

Copy-paste source for App Store Connect. Keep in sync with releases.

Renamed from "iPadUAE" for resubmission (guideline 5.2.5 — "iPad" is not
permitted inside a product name). Repo/bundle ID/internal target name are
unchanged; only App Store metadata and the on-device display name changed.

## Name (30 chars max)

    Amigo — Amiga Emulator

## Subtitle (30 chars max)

    Classic Amiga Emulator

    (Decided 2026-08-18. ASC already held this string; the doc's older
    "Classic Amiga computing" was the odd one out and has been dropped.
    The German subtitle is deliberately NOT a translation of it —
    "Klassisches Amiga-Erlebnis" avoids repeating "Amiga Emulator",
    which the app name already carries.)

## Promotional Text (170 chars, changeable without review)

LIVE on 0.7.1 since 2026-08-18. The 0.7.1 What's New in ASC is the 0.7.0
list (the "prepend" note below became a replace), so the Reddit-feedback
batch is announced here instead — promo text is the only field editable
without a review.

    New in 0.7.1: CD32 console with CD/CHD images, drag with touch for
    Deluxe Paint, cursor keys fixed, LHA/LZX/7z archives, and an in-app
    Controls & Help screen.

    (158 chars. Set as one line; wrapped here for readability.)

Evergreen fallback, for when the 0.7.1 news goes stale:

    Full classic Amiga experience: RTG graphics, 68000–68060, touch or
    trackpad pointer, hardware keyboards and controllers. Free and open
    source, no ads.

## Description (4000 chars max)

    Amigo brings the classic Commodore Amiga to your iPhone and iPad. It
    is a native
    port of WinUAE, the most accurate Amiga emulator, running the complete
    range of classic machines from a stock A500 to a 68060 workstation with
    RTG graphics and networking.

    FEATURES

    • Emulates 68000–68060 CPUs, OCS/ECS/AGA chipsets, FPU and MMU
    • RTG graphics card (Picasso96-compatible) for high-resolution
      Workbench desktops
    • Fast interpreter core: a 68060 benchmarks faster than desktop-class
      emulators without JIT
    • 1:1 touch pointer — the Amiga mouse follows your finger — or classic
      trackpad-style relative mode, with two-finger scrolling in both
    • Apple Pencil support: tap and double-tap on Pencil 2 and Pro;
      hover pointer and squeeze-to-click with Apple Pencil Pro
      (hover needs an M2 or newer iPad)
    • TV output via USB-C or AirPlay — fullscreen Amiga on the big screen
    • Save states with automatic saving
    • Bluetooth game controllers — plug and play, with CD32 pad mode,
      port routing and autofire
    • Hardware keyboards, mice and trackpads supported
    • Virtual Amiga keyboard, numpad, function keys and joystick overlays
    • Floppy images (ADF/ADZ/DMS) and hard drive images (HDF, RDB and
      plain), added via the Files app
    • Any folder in the Files app as an Amiga hard drive, read and write
    • Internet access for Amiga software through the bsdsocket library
    • Save and switch between named machine configurations
    • Starts right away with the bundled open-source AROS Kickstart
      replacement — ideal for Workbench and AmigaOS software; most
      original floppy games want a real Kickstart ROM

    BRING YOUR OWN SYSTEM

    Amigo includes no Amiga operating system, games or copyrighted ROMs.
    If you own Kickstart ROMs and AmigaOS (for example from a licensed
    distribution), copy them into the Amigo folder in the Files app for
    the authentic experience. The bundled AROS ROM lets you start with no
    Amiga files at all and runs a good deal of Workbench software, but it
    is a replacement rather than a copy: most original floppy games drive
    the hardware through the real Kickstart and will not boot on it. If
    you are here for games, add a Kickstart ROM.

    FREE SOFTWARE

    Amigo is free, with no ads, purchases or accounts. It is licensed
    under the GNU GPL v2; the complete source code for every released
    build is available at github.com/thomas-luebker/Amigo.

    Based on WinUAE by Toni Wilen; original UAE by Bernd Schmidt.
    Amiga is a trademark of Amiga Corporation. This app is not affiliated
    with or endorsed by the trademark holder.

## Keywords (100 chars max, comma-separated, no spaces)

    amiga,emulator,retro,workbench,uae,winuae,68000,adf,hdf,whdload,a500,a1200,rtg,cd32,gamepad

    (91 chars, 9 spare. `cd32` and `gamepad` added 2026-08-23 for the
    0.7.5 submission — both shipped features and real search terms that
    the list omitted. Keywords are VERSION-SCOPED: this only takes effect
    when pushed to the 0.7.5 App Store version record, which must exist
    and be editable (Prepare for Submission) first.

    `joystick` also fits — all three together are exactly 100, the limit.
    Left off deliberately: `gamepad` already covers the pad, and sitting
    exactly on the cap leaves no room if a term ever needs adjusting.

    Previous value was 78 chars — a stray leading space was live through
    0.7.1 and trimmed on 0.7.2. "Commodore" deliberately omitted —
    third-party trademarks in keywords are a rejection trigger; "amiga"
    is needed for search and is standard across shipping emulators.)

## 0.8.4 — build 20261224 from `233561f` (branch duo-followups; numpad beside the keyboard, landscape iPhone extras row, folders as drives, automatic RTG acceleration), uploaded 2026-12-25 12:59 PST, VALID, attached to the new 0.8.4 iOS record (PREPARE_FOR_SUBMISSION, not submitted); What's New, promo and the folder line in the description pushed and read back (en/de); tag `v0.8.4`; earlier: 20261223 (probably `fad48d7`) uploaded 2026-12-23 01:28 PST

TestFlight first. No App Store Connect record yet (0.8.3 is live since
2026-12-19), and the texts below are only for when 0.8.4 goes to the store.

en-US What's New, draft:

    • CRT scanlines you can see: the lines now follow the Amiga's own picture lines. Before, they were too fine for iPhone and iPad screens and only made the picture darker.
    • Fit and Fill: the picture now glides to its new size instead of jumping.
    • iPhone Duo: the buttons beside the picture stay clear of Live Activities and line up with the clock. The picture and keyboard buttons keep working after you turn the closed Duo.
    • Mouse on iPhone: a connected Bluetooth mouse now moves the Amiga pointer. Turn on AssistiveTouch in iOS Settings first; Controls & Help shows where. Slow mouse movement is also more precise, on iPad too.
    • Floppies stay in the drives when a machine change restarts the Amiga.
    • New switch for Slow RAM (Menu › Machine): some old games and demos need the 512 K, others fail with it.
    • A long press on the keyboard or picture button only opens the extra buttons; it no longer triggers the button itself as well.
    • New Blitter setting for the 020 and faster (Menu › Machine): Normal, Cycle-exact or Immediate. Normal now makes the CPU wait for a busy blitter, as WinUAE does. That can fix graphics glitches in older games.
    • Choose the FPU on the 020 and 030: none, 68881 or 68882.
    • The numpad no longer covers the keyboard: it sits beside it, as on a real Amiga, or above it on an iPhone held upright. On an iPhone held sideways the extra buttons now line up in a row instead of running off the screen.
    • Folders as hard drives: Menu › Hard Drives › Add Folder as Drive. The Amiga reads and writes the folder directly, from Amigo's own HardDrives folder, iCloud Drive or anywhere else in Files. No more rebuilding an HDF to move files back and forth.
    • Graphics card screens with more than 256 colours always draw correctly now. The RTG Accel switch is gone: Amigo speeds up 256-colour screens by itself and leaves the rest to the Amiga.

de-DE What's New, draft:

    • Sichtbare CRT-Scanlines: Die Linien folgen jetzt den Bildzeilen des Amiga. Vorher waren sie für die Displays von iPhone und iPad zu fein und machten das Bild nur dunkler.
    • Fit und Fill: Das Bild gleitet jetzt in die neue Größe, statt zu springen.
    • iPhone Duo: Die Tasten neben dem Bild kommen Live-Aktivitäten nicht mehr in die Quere und liegen auf einer Linie mit der Uhr. Bild- und Tastaturtaste funktionieren auch nach dem Drehen des zugeklappten Duo.
    • Maus am iPhone: Eine verbundene Bluetooth-Maus bewegt jetzt den Amiga-Zeiger. Vorher AssistiveTouch in den iOS-Einstellungen einschalten; wo, steht unter Controls & Help. Langsame Mausbewegungen sind außerdem genauer, auch auf dem iPad.
    • Disketten bleiben im Laufwerk, wenn eine Änderung an der Maschine den Amiga neu startet.
    • Neuer Schalter für Slow RAM (Menü › Machine): Manche alten Spiele und Demos brauchen die 512 K, andere laufen damit nicht.
    • Langes Drücken auf die Tastatur- oder Bildtaste öffnet nur noch die Zusatztasten und löst die Taste nicht mehr mit aus.
    • Neue Blitter-Einstellung ab dem 020 (Menü › Machine): Normal, Cycle-exact oder Immediate. Bei Normal wartet die CPU jetzt wie in WinUAE auf einen beschäftigten Blitter. Das kann Grafikfehler in älteren Spielen beheben.
    • FPU-Wahl für 020 und 030: keine, 68881 oder 68882.
    • Der Ziffernblock verdeckt die Tastatur nicht mehr: Er sitzt wie beim echten Amiga daneben, auf dem iPhone im Hochformat darüber. Im Querformat liegen die Zusatztasten auf dem iPhone jetzt in einer Reihe, statt aus dem Bild zu laufen.
    • Ordner als Festplatte: Menü › Hard Drives › Add Folder as Drive. Der Amiga liest und schreibt den Ordner direkt, ob im HardDrives-Ordner von Amigo, in iCloud Drive oder an einem anderen Ort in der Dateien-App. Kein Umweg mehr über eine neu gebaute HDF.
    • Bildschirme der Grafikkarte mit mehr als 256 Farben werden jetzt immer richtig gezeichnet. Der Schalter RTG Accel entfällt: Amigo beschleunigt 256-Farben-Bildschirme von selbst und überlässt den Rest dem Amiga.

Promotional text, draft:

    New in 0.8.4: folders as Amiga hard drives, a Bluetooth mouse on iPhone, CRT scanlines you can see, and a numpad beside the keyboard.

de-DE promotional text, draft:

    Neu in 0.8.4: Ordner als Amiga-Festplatte, Bluetooth-Maus am iPhone, sichtbare CRT-Scanlines und ein Ziffernblock neben der Tastatur.

TestFlight (What to Test):

    1. Scanlines: Menu › Display › CRT Scanlines. Step through Light, Medium and Heavy on a bright Workbench. Can you see lines at a normal viewing distance, and not just a darker picture? Are the three steps different enough? Any uneven bands?
    2. Fit and Fill: tap the arrow button. The picture should glide to its new size while the button changes colour. Also try tapping quickly twice, and with scanlines on.
    3. iPhone Duo with a Live Activity running (a timer or a screen recording): open Amigo, or switch back to it. The buttons should wait until the activity has faded, then move up. Nothing should overlap.
    4. The same with Menu › Display › Show Status Bar: On. The buttons should sit below the clock, in line with it.
    5. iPhone Duo closed: turn it from portrait to landscape with the hinge at the bottom, and back. The arrow and keyboard buttons should work in every position.
    6. Bluetooth mouse on an iPhone (pair it under iOS Settings › Accessibility › Touch › AssistiveTouch › Devices, AssistiveTouch on). The Amiga pointer should follow without clicking first. One click = one click, double-click opens an icon, dragging works, the right button opens the Amiga menus. Clicking Amigo's own buttons must not click in the Amiga. Try 1:1 Mouse on and off, and once with AssistiveTouch off.
    7. iPhone Duo: open it while Amigo is running, from portrait and from landscape. The keyboard and disk buttons should be in the lower corner at once, not slide there from the middle.
    8. Insert a floppy, change something under Menu › Machine and restart. The floppy should still be in the drive. After closing Amigo completely and opening it again, the drives are empty, as before.
    9. Menu › Machine › Slow RAM off: SysInfo should no longer show the 512 K.
    10. Hold the keyboard button, then the arrow button: only the extra buttons should appear. A short tap works as before.
    11. Menu › Machine › A1200: the new Blitter setting has three modes, and FPU offers None, 68881 and 68882. Apply each and check that the Amiga restarts normally. On the A500 the Blitter setting is greyed out and there is no FPU choice.
    12. An older game on an A1200 setup with Blitter on Normal, ideally F/A-18 Interceptor: are the graphics clean? Does Cycle-exact still run at a playable speed?
    13. Keyboard and numpad together (hold the keyboard button, then tap the # button). iPhone sideways and iPad: the numpad sits right of the keyboard, same height, nothing overlaps. iPhone upright: it sits above the keyboard. On an iPhone held sideways, the extra buttons appear in a row next to the keyboard button and none is cut off.
    14. Menu › Hard Drives › Add Folder as Drive: pick a folder, once in Amigo › HardDrives and once in iCloud Drive. It appears as DHx: on the Workbench. Copy a file onto it on the Amiga and check that it shows up in Files, and the other way round. Close Amigo completely, open it again: the iCloud folder must still be there and writable.
    15. A Workbench with RTG in 16 or 24 bit (Machine › RTG Graphics Card, Picasso96 mode with more colours): window gadgets and icons must be drawn, not blank. Also try an 8-bit mode: is it as fast as before?
    16. If Amigo crashes, open it again and send Files › Amigo › amigo-log.prev.txt.

## 0.8.3 — build 20261219 from `534377a` (branch duo-followups), uploaded 2026-12-18 09:18 PST, VALID, submitted for review 2026-12-18 17:42 UTC (WAITING_FOR_REVIEW, tag `v0.8.3`); What's New + promo pushed and read back (en/de)

For Jan's stream on the iPhone Duo. The store still has 0.8.0, so this
What's New also covers 0.8.1 and 0.8.2 (TestFlight only).

en-US What's New, draft:

    • iPhone Duo: closed, or open in landscape, the buttons now sit in the column beside the Amiga picture instead of on top of it. Half open on a table, every control sits below the fold.
    • CPU speed: Original, 2× or Maximum (Menu › Machine). 2× doubles the speed and stays far cooler than Maximum. In Low Power Mode, Amigo runs at Original speed.
    • Full screen: the status bar is hidden while the Amiga runs. Menu › Display › Show Status Bar brings it back.
    • Fit or Fill: the arrow button switches between the whole picture and a larger one that covers the screen down to the bottom edge. Stretch is still in Menu › Display. On the iPhone Duo, Fit now stays clear of the rounded corners.
    • Apple keyboard: prefer the standard iOS keyboard? Menu › Input & Overlays › Keyboard. An extra row adds Esc, Ctrl, the Amiga keys, cursor keys and F1–F10.
    • Settings explain themselves: display, input, machine and controller settings now say what they do, and descriptions that were invisible on iOS 27 are back.
    • 1:1 mouse and touch: clicks land where you point, not at the previous position.
    • Amiga+G and Amiga+Q reach the Amiga, the \ key types again, and the ECS setting is a full ECS machine.
    • Steadier sound after a hiccup, and VoiceOver names for all on-screen buttons.

de-DE What's New, draft:

    • iPhone Duo: Zugeklappt oder aufgeklappt im Querformat liegen die Tasten jetzt in der Spalte neben dem Amiga-Bild statt darauf. Halb geöffnet auf dem Tisch liegen alle Bedienelemente unterhalb des Falzes.
    • CPU-Geschwindigkeit: Original, 2× oder Maximum (Menü › Machine). 2× verdoppelt das Tempo und bleibt deutlich kühler als Maximum. Im Stromsparmodus läuft Amigo mit Original-Geschwindigkeit.
    • Vollbild: Die Statusleiste ist ausgeblendet, solange der Amiga läuft. Menü › Display › Show Status Bar bringt sie zurück.
    • Fit oder Fill: Die Pfeiltaste wechselt zwischen dem ganzen Bild und einem größeren, das den Bildschirm bis zum unteren Rand füllt. Stretch gibt es weiterhin unter Menü › Display. Auf dem iPhone Duo bleibt Fit jetzt frei von den runden Ecken.
    • Apple-Tastatur: Lieber die normale iOS-Tastatur? Menü › Input & Overlays › Keyboard. Eine Zusatzzeile bringt Esc, Ctrl, die Amiga-Tasten, Cursortasten und F1–F10.
    • Einstellungen erklären sich selbst: Bei Anzeige, Eingabe, Maschine und Controller steht jetzt, was sie tun, und unter iOS 27 unsichtbare Beschreibungen sind wieder da.
    • 1:1-Maus und Touch: Klicks landen dort, wo du hinzeigst, nicht an der vorherigen Position.
    • Amiga+G und Amiga+Q kommen beim Amiga an, die Taste \ funktioniert wieder, und die Einstellung ECS ist eine vollständige ECS-Maschine.
    • Stabilerer Ton nach Aussetzern und VoiceOver-Namen für alle Tasten auf dem Bildschirm.

Promotional text, draft:

    New in 0.8.3: iPhone Duo buttons beside the picture, the Apple keyboard as an option, a cooler 2× CPU speed, and settings that explain themselves.

de-DE promotional text, draft:

    Neu in 0.8.3: Tasten neben dem Bild auf dem iPhone Duo, Apple-Tastatur als Option, kühlere 2×-CPU-Geschwindigkeit und Einstellungen, die sich selbst erklären.

TestFlight (What to Test), for Mirco on the iPhone Duo:

    1. Buttons: closed, and open in landscape, they should sit in the
       column beside the picture, clear of the camera, in every rotation.
       Tabletop should look like 0.8.2, with the joystick a little higher.
    2. Apple keyboard: Menu › Input & Overlays › Keyboard: Apple. Type in a
       Shell, try the extra key row, and fold or rotate with the keyboard
       open. It types as a US keyboard; umlauts are left out.
    3. Sound: play something with music for ten minutes. Any crackling?
    4. 1:1 mouse: tap icons and gadgets. Does every tap hit its target?
    5. Disk button: please tap it a lot. If Amigo crashes, open it again
       and send Files › Amigo › amigo-log.prev.txt.
    6. Picture: the arrow button switches between Fit and Fill. Fit: no
       corner cut off, same margin at the top and bottom. Fill: the picture
       reaches the bottom edge. Is the home indicator in the way?
    7. Menu › Display › Show Status Bar: On. Clock and battery should sit
       above the buttons in the side column. Too crowded? What happens
       with a Live Activity running?

## 0.8.2 — build 20261211 from `9e1e645` (branch duo-followups), on TestFlight (uploaded 2026-12-11 06:32 PST, VALID)

The speed steps Mirco asked for against the heat on his Duo: Original /
2× / Maximum. No 3×: WinUAE cannot make it on any CPU Amigo offers
(`docs/BACKLOG.md` → *Power modes*, with the measurements). The build
also carries everything in 0.8.1 below, so the TestFlight text covers both.

en-US What's New, draft:

    • New CPU speed step: Original, 2× and Maximum (Menu › Machine). 2× doubles the speed of the Amiga's CPU and still lets your device rest between frames, so it stays far cooler than Maximum. Display Sync now sits right next to it.
    • Low Power Mode: while iOS saves power, Amigo runs at Original speed and goes back to your setting afterwards. The menu shows when this is happening.

de-DE What's New, draft:

    • Neue CPU-Geschwindigkeit: Original, 2× und Maximum (Menü › Machine). 2× verdoppelt das Tempo der Amiga-CPU und lässt dein Gerät zwischen den Bildern trotzdem ruhen – es bleibt deutlich kühler als bei Maximum. Display Sync liegt jetzt direkt daneben.
    • Stromsparmodus: Solange iOS Strom spart, läuft Amigo mit Original-Geschwindigkeit und kehrt danach zu deiner Einstellung zurück. Das Menü zeigt an, wenn das passiert.

TestFlight (What to Test), for Mirco on the iPhone Duo. This build also
has the 0.8.1 changes (tabletop, status bar), which are on TestFlight as
0.8.1 with their own notes below.

    Speed and heat (the reason for this build): Menu › Machine › CPU Speed
    now has Original, 2× and Maximum, with Display Sync next to it. Please
    play the same game or demo for ~15 minutes at each of Original, 2× and
    Maximum, and tell us how warm the Duo gets and how much battery each
    takes (Settings › Battery shows Amigo's share). Also try Maximum with
    Display Sync on. Is 2× fast enough for what you run? Then turn on Low
    Power Mode in Control Center: the main menu should say
    "Speed: Original (Low Power Mode)" and the Amiga should slow down; turn
    it off and your setting comes back. Machine › CPU Speed should still
    show your own choice the whole time.

## 0.8.1 — build 20261211 from `1f9d35b`, on TestFlight (uploaded 2026-12-11 02:38 PST, VALID)

Mirco's first two follow-ups from 0.8.0 on his iPhone Duo: tabletop
controls below the fold, and full screen without the status bar
(code at `1f9d35b`; the upload came five minutes after that commit and
before the speed steps). The third, the speed steps, became its own
release, 0.8.2, which carries all of this too. If 0.8.1 never goes to App
Store review on its own, fold these bullets into 0.8.2's What's New.
Only the • lines are pushed by `scripts/asc-push-metadata.py`.

en-US What's New, draft:

    • iPhone Duo, tabletop posture: every control now sits below the fold, next to the keyboard and joystick. The upper half shows only the Amiga picture.
    • Full screen: the status bar (clock, battery) is hidden while the Amiga runs. Want the clock back? Menu › Display › Show Status Bar.

de-DE What's New, draft:

    • iPhone Duo im Tischmodus: Alle Bedienelemente liegen jetzt unterhalb des Falzes, neben Tastatur und Joystick. Die obere Hälfte zeigt nur noch das Amiga-Bild.
    • Vollbild: Die Statusleiste (Uhrzeit, Akku) ist ausgeblendet, solange der Amiga läuft. Wer die Uhr zurück möchte: Menü › Display › Show Status Bar.

TestFlight (What to Test), for Mirco on the iPhone Duo:

    Tabletop (half open, flat on the table): the upper half should show only
    the Amiga picture. The display, keyboard, disk and gear buttons are in a
    row just below the fold. Check that:
    1. Nothing sits on the upper half or on the fold, with the keyboard
       showing, with only the joystick showing, and with both hidden.
    2. The gear menu and the disk panel open downward over the keyboard, and
       everything in them can be reached (the menu scrolls).
    3. A long press on the keyboard or picture button opens its extra
       buttons to the right; the F-key bar and the numpad also stay in the
       lower half.
    4. Touches on the picture still reach the Amiga everywhere outside the
       buttons.
    Full screen: no clock or battery at the top, on the outer and the inner
    display, in every posture. Menu › Display › Show Status Bar brings them
    back. With the status bar off, does the picture use the extra room, and
    does the home indicator fade out after a few seconds?
    Book and flat should look exactly like 0.8.0.


## 0.8.0 — build 20261210 (submitted for review 2026-12-10)

Covers everything since the live 0.7.8. 0.7.10 was never submitted (its
review submission stayed a draft), so its changes are folded in here and
its App Store Connect record became the 0.8.0 one. 20261210 is Xcode's
renumbered re-upload of the 20261209 archive (commit 21c0594).

en-US What's New, draft:

    New in 0.8.0: iPhone Duo support.
    • Tabletop posture: the Amiga picture stays above the fold, and the keyboard and joystick open below it, side by side if you use both.
    • Book posture: the picture stays on the left, keyboard and joystick on the right.
    • Fixed: Amigo could slow down a lot while the on-screen keyboard was open.
    • Fixed: after turning the device to landscape, minimising Amigo or opening the menu, the picture could keep its portrait layout or end up squashed to one side, with the mouse pointer out of step.
    • Ready for the upcoming iPad version of Amiga Imager: an image built there opens straight in Amigo, with the CPU, memory and RTG it was built for. Your previous setup is kept as "Before Amiga Imager image" in Configurations.
    • While Amigo asks what to do with such an image, the Amiga waits instead of booting your previous setup behind the question.

Promotional text, draft:

    New in 0.8.0: iPhone Duo support. Picture above the fold, keyboard and joystick below. Plus a smoother on-screen keyboard and layout fixes.

de-DE What's New, draft:

    Neu in 0.8.0: Unterstützung für das iPhone Duo.
    • Tischmodus: Das Amiga-Bild bleibt oberhalb des Falzes, Tastatur und Joystick öffnen sich darunter, auch beide nebeneinander.
    • Buchmodus: Das Bild bleibt links, Tastatur und Joystick liegen rechts.
    • Behoben: Amigo konnte bei geöffneter Bildschirmtastatur stark ausgebremst werden.
    • Behoben: Nach dem Drehen ins Querformat, dem Minimieren von Amigo oder dem Öffnen des Menüs konnte das Bild im Hochformat-Layout bleiben oder zur Seite gestaucht sein und der Mauszeiger nicht mehr stimmen.
    • Vorbereitet für die kommende iPad-Version von Amiga Imager: Ein dort gebautes Image öffnet sich direkt in Amigo, mit der CPU, dem Speicher und der RTG-Grafik, für die es gebaut wurde. Dein bisheriges Setup bleibt unter „Before Amiga Imager image" in den Configurations erhalten.
    • Während Amigo fragt, was mit so einem Image passieren soll, wartet der Amiga, statt im Hintergrund dein bisheriges Setup zu booten.

de-DE promotional text, draft:

    Neu in 0.8.0: Unterstützung für das iPhone Duo. Bild oberhalb des Falzes, Tastatur und Joystick darunter. Dazu eine flüssigere Bildschirmtastatur und Layout-Korrekturen.

TestFlight (What to Test): In tabletop posture, dismiss the keyboard and
enable the joystick. Reopen the keyboard and verify that both controls fit
below the fold. Rotate to book, use the keyboard and joystick on the right,
and flatten the device to restore the full picture. Repeat keyboard open
and close on a conventional iPhone and iPad.

## 0.7.10 — build 20261018 uploaded 2026-12-02 from Xcode and attached to the 0.7.10 record; What's New + promo pushed and read back (en/de). TestFlight: "looks good" (Thomas, 2026-12-05). 2026-12-05: the record is READY_FOR_REVIEW, added to a review submission that has not been sent yet. Same code as 20261017 (uploaded 10-17, never submitted). 0.7.9 was never submitted, so this one goes to review

### What's New / What to Test

en-US What's New, draft:

    • Ready for the upcoming iPad version of Amiga Imager (not released yet): an image built there opens straight in Amigo, with the CPU, memory and RTG it was built for. Your previous setup is kept as "Before Amiga Imager image" in Configurations.
    • While Amigo asks what to do with such an image, the Amiga waits: your previous setup no longer starts booting behind the question.
    • Fixed: after turning the iPad to landscape, minimising Amigo or opening the menu, the picture could keep its portrait layout or end up squashed to one side, with the mouse pointer out of step, even after a restart.

TestFlight (What to Test): with Amiga Imager 0.64 for iPad, use Open in Amigo once with Amigo closed and once with it running. The Amiga behind the question should stay still; Boot starts the new image, Not Now carries on where you were. Also minimise Amigo and open the menu with an RTG Workbench running: the picture should stay full size and the pointer should follow your finger.

de-DE What's New, draft:

    • Vorbereitet für die kommende iPad-Version von Amiga Imager (noch nicht erschienen): Ein dort gebautes Image öffnet sich direkt in Amigo, mit der CPU, dem Speicher und der RTG-Grafik, für die es gebaut wurde. Dein bisheriges Setup bleibt unter „Before Amiga Imager image" in den Configurations erhalten.
    • Während Amigo fragt, was mit so einem Image passieren soll, wartet der Amiga: Dein bisheriges Setup bootet nicht mehr im Hintergrund.
    • Behoben: Nach dem Drehen ins Querformat, dem Minimieren von Amigo oder dem Öffnen des Menüs konnte das Bild im Hochformat-Layout bleiben oder zur Seite gestaucht sein und der Mauszeiger nicht mehr stimmen, auch nach einem Neustart.

Promotional text, draft:

    New in 0.7.10: the picture no longer keeps its portrait layout in landscape on iPadOS 27. Also ready for the upcoming iPad version of Amiga Imager.

de-DE promotional text, draft:

    Neu in 0.7.10: Im Querformat bleibt das Bild unter iPadOS 27 nicht mehr im Hochformat-Layout. Außerdem vorbereitet für die kommende iPad-Version von Amiga Imager.

## 0.7.9 — on TestFlight 2026-10-12 (build 20261012), not yet submitted

### What's New / What to Test (en)

New in 0.7.9:
• Ready for the upcoming iPad version of Amiga Imager (not released yet): an image built there opens straight in Amigo, with the CPU, memory and RTG it was built for. Your previous setup is kept as "Before Amiga Imager image" in Configurations.

TestFlight (What to Test): this only works with the iPad version of Amiga Imager, which is in TestFlight and not on the App Store yet. If you test both: build an image in Amiga Imager 0.61 → Open in Amigo → Boot, and check that it reaches Workbench without a "CPU library is missing" message. Without Amiga Imager for iPad, nothing changes in Amigo.

Promotional text, draft (en):

    New in 0.7.9: ready for the upcoming iPad version of Amiga Imager. Images built there open straight in Amigo, with the right CPU.

de-DE What's New, draft:

    • Vorbereitet für die kommende iPad-Version von Amiga Imager (noch nicht erschienen): Ein dort gebautes Image öffnet sich direkt in Amigo, mit der CPU, dem Speicher und der RTG-Grafik, für die es gebaut wurde. Dein bisheriges Setup bleibt unter „Before Amiga Imager image" in den Configurations erhalten.

de-DE promotional text, draft:

    Neu in 0.7.9: vorbereitet für die kommende iPad-Version von Amiga Imager. Dort gebaute Images öffnen sich direkt in Amigo, mit der passenden CPU.

The App Store profile now carries App Group `group.de.amiga-imager` (needed by the handover).

## 0.7.8 — LIVE 2026-10-08 (build 20261007); the 10-15 "not public" note was wrong (iTunes lookup and App Store Connect both say 0.7.8, on sale)

Build `20261007`, `MARKETING_VERSION 0.7.8`. Two fixes, drafted from
`git log a5a8985..HEAD`:

- **Apple Pencil in TVPaint now lines up.** Two causes, both fixed: the
  tablet was fed window coordinates instead of picture coordinates, and
  the virtual Wacom ignored TVPaint's `SC15240,15240` scale command, so
  ink stopped about ⅔ across and ½ down. Checked on the M4 iPad
  2026-10-07: "much better", strokes reach every edge of a 1280×720 RTG
  screen, and line width follows pressure within a stroke.
- **iCloud sync now pulls files onto a second device** (GitHub issue #3).
  Files not yet downloaded were only recognised by the old `.icloud`
  placeholder name, so on current iOS a second device never requested
  them. **Not yet verified across two devices**, which is the case
  TestFlight should cover.

TestFlight "What to Test" (en):

    Two fixes in this build:
    • iCloud: on a SECOND device signed in to the same iCloud account,
      open iCloud Sync… and tap Sync Now. Setups and save states from
      your other device should arrive ("N downloading", then "N down"
      about 20 seconds later). With "Also sync disks, hard drives &
      ROMs" on, unmounted disk images should follow
    • Apple Pencil in TVPaint: with Serial Tablet on and TVPaint's tablet
      Type set to "Wacom A4+ Pressure", draw in all four corners and the
      centre — the ink should land under the Pencil tip. Pressure should
      change the line width
    Nothing else changed since 0.7.7.

en-US What's New, draft:

    • iCloud sync now brings your setups, save states and (if enabled) disks down onto your other devices — before, a second iPad or iPhone could upload but never received anything
    • Apple Pencil in TVPaint: the ink now lands under the Pencil tip across the whole screen. Set TVPaint's tablet type to "Wacom A4+ Pressure"
    • The iCloud panel shows files that are still downloading

Promotional text, draft:

    New in 0.7.8: iCloud sync now reaches your other devices, and the Apple Pencil lines up in TVPaint across the whole screen.

de-DE What's New, draft:

    • Die iCloud-Synchronisierung holt Setups, Spielstände und (falls aktiviert) Disketten jetzt auch auf deine anderen Geräte — bisher konnte ein zweites iPad oder iPhone hochladen, aber nichts empfangen
    • Apple Pencil in TVPaint: Die Farbe landet jetzt auf dem ganzen Bildschirm unter der Stiftspitze. In TVPaint den Tablet-Typ „Wacom A4+ Pressure" wählen
    • Das iCloud-Panel zeigt Dateien, die noch geladen werden

de-DE promotional text, draft:

    Neu in 0.7.8: Die iCloud-Synchronisierung erreicht jetzt deine anderen Geräte, und der Apple Pencil trifft in TVPaint auf dem ganzen Bildschirm.

## 0.7.7 — LIVE 2026-09-09 (submitted 09-08, build 20260908); all metadata verified by read-back

> [!success] Submitted 2026-09-08 — `WAITING_FOR_REVIEW` with build `20260908` attached
> **The Description went up separately.** `asc-push-metadata.py` pushes only
> What's New and promo text, so the 0.7.7 record inherited 0.7.6's
> description and the 09-07 AROS rewording was NOT on it at submission.
> Patched both locales directly on `appStoreVersionLocalizations` after
> submission — **ASC accepts a description PATCH in WAITING_FOR_REVIEW** —
> read-back MATCHES: en-US 2,431 chars, de-DE 2,657. The md text is
> hard-wrapped; it was unwrapped paragraph-wise (bullets stay one line each)
> before sending. Worth folding into the script.
> **Keywords were left alone:** de-DE is still `spiele,klassiker` without
> `cd32`/`gamepad` (undecided which German term to drop; see 0.7.6 notes).
> **Stray build `20260909`** (a second archive, 4 min later) is on ASC,
> unattached; it consumed tomorrow's number — next build is `20260909.1`.

> [!success] Pushed 2026-09-08 with `scripts/asc-push-metadata.py 0.7.7 --push`
> against version record `d215ad52` (PREPARE_FOR_SUBMISSION, both
> localizations already present). Read-back MATCHES on all four fields:
> en-US 798 / 157, de-DE 917 / 161 chars. This cleared the two "What's New
> — This field is required" errors ASC showed on the version page.

Build `20260908`, `MARKETING_VERSION 0.7.7`. No emulator-core change: the
release is the onboarding work that answers the two 2★ reviews (a ROM
imported but never selected; an OCS floppy handed to the default A1200),
plus the reworded Description above, which can only ship with a
submission. Drafted from `git log 97b20d4..HEAD`.

TestFlight "What to Test" (en):

    This build is about the first five minutes. Please try it as if you
    had never used Amigo:
    • Import a Kickstart ROM with "Import Files…" — the notice should now
      tell you to select it under Kickstart ROM…
    • Open Kickstart ROM… before selecting: it should say your ROM is
      there but AROS is still active
    • Insert a game ADF while still on AROS, then open the disk panel and
      tap "Disk not booting? Check setup…" — does the sheet open, read
      right, and close cleanly? Tap Copy and paste the report into your
      feedback
    • Repeat with your ROM selected and the A500 preset: the same check
      should come back mostly green
    • If you own Amiga Forever ROMs: import rom.key with Import Files…
      and confirm the ROM boots
    Nothing in the emulator itself changed since 0.7.6.

en-US What's New, draft:

    • "Why won't it boot?" — a new setup check in Controls & Help and in the disk panel. It reads your Kickstart, machine and disk and names the mismatch: AROS still selected, a ROM that is not a Kickstart, an Amiga Forever ROM without its key, a fast A1200 given an A500-era game, a data disk that cannot boot. It changes nothing; Copy puts the report on the clipboard
    • The help panel now opens with Getting Started: import a ROM, select it, pick the machine preset, insert the disk
    • The Kickstart list says when a ROM is imported but the built-in AROS ROM is still active, and which machine preset suits games
    • Importing a ROM now reminds you to select it
    • Amiga Forever's rom.key can be imported from inside the app
    • New Quick Start guide: github.com/thomas-luebker/Amigo › docs › QUICKSTART.md

Promotional text, draft:

    New in 0.7.7: "Why won't it boot?" — a setup check that names the mismatch between your Kickstart, machine and disk, plus a Getting Started guide in the app.

de-DE What's New, draft:

    • „Warum startet es nicht?" — eine neue Konfigurationsprüfung unter „Controls & Help" und im Disketten-Panel. Sie liest Kickstart, Maschine und Diskette und benennt, was nicht zusammenpasst: AROS noch ausgewählt, eine Datei, die kein Kickstart ist, ein Amiga-Forever-ROM ohne Schlüssel, ein schneller A1200 mit einem A500-Spiel, eine Datendiskette, die nicht booten kann. Sie ändert nichts; „Copy" legt den Bericht in die Zwischenablage
    • Die Hilfe beginnt jetzt mit „Getting Started": ROM importieren, auswählen, Maschinen-Preset wählen, Diskette einlegen
    • Die Kickstart-Liste sagt, wenn ein ROM importiert, aber noch das eingebaute AROS-ROM aktiv ist — und welches Preset zu Spielen passt
    • Nach dem Import eines ROMs erinnert die App daran, es auszuwählen
    • Die rom.key von Amiga Forever lässt sich jetzt in der App importieren
    • Neuer Quick-Start-Leitfaden: github.com/thomas-luebker/Amigo › docs › QUICKSTART.md

de-DE promotional text, draft:

    Neu in 0.7.7: „Warum startet es nicht?" — eine Prüfung, die benennt, was zwischen Kickstart, Maschine und Diskette nicht zusammenpasst, plus Einstieg in der App.

## 0.7.6 — SUBMITTED FOR REVIEW 2026-08-26 (metadata verified by read-back)

Build `20260825`, `MARKETING_VERSION 0.7.6`. Archive at
`build/Amigo.xcarchive`. Two user-reported bugs fixed, both verified on
real hardware the day they arrived, plus Apple Pencil pressure.

Drafted from `git log 5b15217..HEAD`, per the warning below — not from a
release commit.

en-US What's New, draft (needs pushing to ASC):

    • AHI sound works again — the emulated sound card was never actually placed on the Amiga's expansion bus, so drivers found nothing to open. Existing setups repair themselves on the next launch
    • Apple Pencil pressure reaches the Amiga. Turn on Pencil Pressure in Input & Overlays for programs that read tablet pressure through the system, such as Deluxe Paint
    • Serial Tablet, in the same menu, puts a Wacom graphics tablet on the Amiga's serial port for programs that drive one themselves. In TVPaint set the tablet type to "Wacom A4+ Pressure"
    • Fixed: the Apple Pencil's own tip could be mistaken for a resting palm and ignored, so taps and strokes went missing or seemed to stick
    • Fixed: the emulated serial port never told the Amiga a byte had been sent, so any program writing to it waited forever. Terminal and comms software could not work at all
    • Fixed: every byte the Amiga sent out of the serial port was doubled

Promotional text, draft:

    New in 0.7.6: Apple Pencil pressure in Amiga paint programs, AHI sound working again, and the serial port fixed — plus Pencil taps no longer mistaken for your palm.

de-DE What's New, draft (needs pushing to ASC):

    • AHI-Sound funktioniert wieder — die emulierte Soundkarte lag nie am Erweiterungsbus des Amiga, weshalb Treiber kein Gerät zum Öffnen fanden. Bestehende Konfigurationen reparieren sich beim nächsten Start selbst
    • Der Druck des Apple Pencil erreicht jetzt den Amiga. Schalten Sie unter „Input & Overlays" den Pencil-Druck ein — für Programme, die Tablett-Druck über das System lesen, etwa Deluxe Paint
    • „Serial Tablet" im selben Menü legt ein Wacom-Grafiktablett an die serielle Schnittstelle des Amiga, für Programme, die ein Tablett selbst ansteuern. In TVPaint als Typ „Wacom A4+ Pressure" wählen
    • Behoben: Die Spitze des Apple Pencil konnte für eine aufliegende Handfläche gehalten und ignoriert werden — Striche und Klicks gingen verloren oder schienen hängen zu bleiben
    • Behoben: Die emulierte serielle Schnittstelle meldete dem Amiga nie, dass ein Byte gesendet war. Programme, die darauf schrieben, warteten endlos — Terminal- und Kommunikationssoftware konnte gar nicht arbeiten
    • Behoben: Jedes Byte, das der Amiga über die serielle Schnittstelle sendete, wurde verdoppelt

de-DE promotional text, draft:

    Neu in 0.7.6: Apple-Pencil-Druck in Malprogrammen, AHI-Sound läuft wieder, serielle Schnittstelle repariert — und die Pencil-Spitze gilt nicht mehr als Handfläche.

> [!success] Pushed and verified 2026-08-26
> Build `20260825` uploaded, metadata pushed with
> `scripts/asc-push-metadata.py 0.7.6 --push` against version record
> `6b3542da`, and **all four fields read back MATCHES**: en-US What's New
> 925 chars / promo 164, de-DE 1,086 / 163. Both localizations already
> existed, so this patched rather than created — no 409 risk. Submitted
> for review the same day.
>
> ASC first refused the submission with *"What's New in This Version —
> This field is required"* for both locales, which is what an uploaded
> build with empty release notes looks like. That is the moment to push
> metadata: the version is in `PREPARE_FOR_SUBMISSION` and localizations
> can still be created.

## 0.7.5 — LIVE on ASC (pushed 2026-08-24, verified by read-back)

**What's New** — en-US 1,254 chars / de-DE 1,371, 11 bullets each.
**Promotional text** — en-US 155 / de-DE 169.
**Keywords** — en-US 91 with `cd32,gamepad`; de-DE unchanged at 91.

en-US What's New, as pushed:

    • Quick controls, bottom-left — one tap shows the Amiga keyboard; hold it for the numpad, function keys and virtual joystick. That used to take three taps through the menu
    • New disk button, bottom-right — swap floppies, hard disks and CDs without opening the menu, and eject and swap now work properly from the disk panel
    • Copy and paste between iOS and the Amiga — text both ways, and pictures from the Amiga to iOS
    • Multiple hard disks at last — mount several HDF images side by side and each appears as its own volume. Eject one and the rest keep running
    • CDs now work beyond the CD32 — mount a CD image on an A1200 or A4000 and the machine actually sees it
    • A floppy speed setting for faster ADF loading, now in the disk panel
    • Sharper drive LEDs — the status bar is no longer blurred when scaled up
    • Fixed a crash when opening some LHA archives as a floppy — the way most WHDLoad titles ship. If Amigo quit on you inserting a .lha, that is this
    • Fixed a start-up hang where the emulator could spin instead of booting
    • Fixed: choosing 32 MB of RTG graphics memory silently disabled the graphics card. The option is gone, and a machine already stuck on it repairs itself on next launch
    • Fixed: the same hard disk image could be mounted twice

Promotional text, as pushed:

    New in 0.7.5: one-tap quick controls, a disk button, copy & paste with iOS, several hard disks at once, and CDs beyond the CD32 — plus the LHA crash fixed.

> [!important] Generate release notes from `git log <last shipped>..HEAD`, never from the release commit
> The first draft of this was built from the 0.7.5 commit message and
> covered barely a third of the release — it missed the quick controls,
> the disk button, iOS copy & paste, CDs beyond the CD32, floppy speed,
> the LED sharpness fix and the start-up hang fix. **0.7.3 and 0.7.4 were
> never released**, so everything since 0.7.2 ships here.
> `git log release/0.7.2..HEAD` is what produces the true list. Length is
> never the constraint — the limit is 4000 chars and the full list used
> 1,254.

## What's New — 0.7.1

    • CD32 console! One tap in the new CD-ROM menu turns Amigo into a
      CD32 — supply the CD32 Kickstart ROM and your CD images (CUE/BIN,
      CCD, MDS, NRG, ISO and space-saving CHD)
    • Drag with touch: tap-then-drag, or hold until the button engages —
      move icons, select, draw in Deluxe Paint. Works on Kickstart 1.3 too
    • Cursor keys now type as cursor keys — the emulated joystick only
      claims them while the Virtual Joystick overlay is shown
    • New Controls & Help screen in the gear menu — every gesture explained
    • New Keyboard Style option: keep the classic see-through overlay, or
      put the screen above the keyboard (great in portrait) — plus a
      Picture Fit/Stretch setting
    • Floppy and Kickstart pickers now open LHA, LZX and 7z archives
    • Fixed: a paired game controller stopped responding after changing
      the machine or Kickstart

    (If 0.7.0's review is cancelled and this ships directly over 0.6.5,
    prepend the 0.7.0 list below.)

## What's New — 0.7.0

    • Amigo now runs on iPhone! Landscape and portrait, with an
      iPhone-sized virtual keyboard
    • Bluetooth game controllers now work — pair one and play. New
      Controller menu with CD32 pad mode, port routing and autofire
    • New CPU Speed setting: "Original" paces like real hardware and
      dramatically reduces battery drain — now the default for classic
      machines. "Maximum" remains for power setups
    • Disk images and Kickstart ROMs are found in subfolders — organize
      your Files › Amigo library however you like
    • Fixed a rare crash when leaving the app
    • If the emulator can't start after a machine change, it now undoes
      that change automatically instead of refusing to launch

## What's New — 0.6.4 (resubmission)

    • Renamed to Amigo — Amiga Emulator
    • Save states: three slots plus an automatic save every five minutes
      — resume exactly where you left off
    • Apple Pencil support: hover pointer, squeeze to click
    • TV output via USB-C and AirPlay
    • Overlay transparency slider; menu always stays above the keyboard

## App Review Information → Notes (for the reviewer)

    Amigo is a retro computer emulator (App Review Guideline 4.7). Key
    facts for review:

    - The app contains NO copyrighted Amiga ROMs, operating systems or
      games. The only bundled system software is the AROS Kickstart
      replacement ROM, an open-source re-implementation licensed under
      the AROS Public License and redistributed by upstream WinUAE for
      years.
    - On first launch the app boots this open-source ROM immediately —
      no downloads, no accounts, nothing to configure. Users who own
      Amiga system files may add their own via the Files app.
    - The app runs no downloaded executable code in the iOS sense: it is
      a pure interpreter (no JIT), the same approach as other approved
      emulators (UTM SE).
    - The app is free software (GPL-2). Complete, buildable source for
      this exact build: https://github.com/thomas-luebker/Amigo
      (tag v0.6.4).
    - No data is collected (see Privacy Nutrition Label / PrivacyInfo).

    RE: Guideline 2.5.8 (previous rejection, this submission). The
    "desktop" shown on first launch is AmigaOS's own graphical shell
    (Workbench) — the emulated computer's own GUI, rendered entirely
    inside the app's own view. This is the same category as already-
    approved emulators that boot a full desktop GUI of the emulated
    system (UTM SE boots Windows/Linux desktops; iDOS 2 boots DOS/
    Windows 3.x). The emulated desktop does not interact with, overlay,
    or replace iOS's Home Screen, Springboard, multitasking UI, or
    notifications — the app cannot launch other iOS apps, cannot add
    icons/widgets to the Home Screen, and is fully contained within its
    own sandboxed window. Happy to provide a screen recording if useful.

## German localization (de-DE) — DE is ~45% of downloads

STATUS 2026-08-18: LIVE IN ASC on version 0.7.2 (PREPARE_FOR_SUBMISSION)
— description, keywords, What's New, promotional text and the German
subtitle are all filled in. Ships with the 0.7.2 submission.

The blocker was structural, not a review window: `POST
/v1/appStoreVersionLocalizations` against a released version returns 409
ENTITY_ERROR.RELATIONSHIP.INVALID, "Cannot create localization after the
app version has been submitted for review". Localizations can only be
added to a version in PREPARE_FOR_SUBMISSION. Creating the 0.7.2 version
record also spawned a second, editable appInfo, which is what unlocked
the German subtitle. Note the de-DE description is stored unwrapped (one
line per paragraph/bullet) so it reflows on iPhone; en-US still carries
the doc's hard wraps.

Before submitting 0.7.2: top both What's New lists with the actual 0.7.2
changes (they currently hold the 0.7.1 batch, which never reached the
store — see the Promotional Text note above), and confirm in the ASC UI
that de-DE inherits the en-US screenshots (it has no sets of its own).

### Subtitle (30 chars max)

    Klassisches Amiga-Erlebnis

### Promotional Text (170 chars)

    Neu in 0.7.1: CD32-Konsole mit CD/CHD-Images, Ziehen per Touch für
    Deluxe Paint, Cursortasten repariert, LHA/LZX/7z-Archive und ein
    Hilfe-Bildschirm für alle Gesten.

    (165 chars. Set as one line. Evergreen fallback below.)

    Das komplette Amiga-Erlebnis: RTG-Grafik, 68000–68060, Touch- oder
    Trackpad-Zeiger, Tastaturen und Controller. Kostenlos und Open
    Source, ohne Werbung.

### Keywords (100 chars max)

    amiga,emulator,retro,workbench,uae,winuae,68000,adf,hdf,whdload,a500,a1200,spiele,klassiker

    (91 chars. "spiele"/"klassiker" replace "rtg" — German search terms
    outrank a niche graphics acronym in the DE storefront.)

### Beschreibung (4000 chars max)

    Amigo bringt den klassischen Commodore Amiga auf iPhone und iPad.
    Die App ist eine native Portierung von WinUAE, dem genauesten
    Amiga-Emulator, und emuliert die gesamte klassische Palette — vom
    A500 bis zur 68060-Workstation mit RTG-Grafik und Netzwerk.

    FUNKTIONEN

    • Emuliert 68000–68060 CPUs, OCS/ECS/AGA-Chipsätze, FPU und MMU
    • RTG-Grafikkarte (Picasso96-kompatibel) für hochauflösende
      Workbench-Desktops
    • Schneller Interpreter-Kern: ein 68060 ist im Benchmark schneller
      als Desktop-Emulatoren ohne JIT
    • 1:1-Touch-Zeiger — die Amiga-Maus folgt dem Finger — oder
      klassischer Trackpad-Modus, mit Zwei-Finger-Scrollen in beiden
    • Apple-Pencil-Unterstützung: Tippen und Doppeltipp mit Pencil 2
      und Pro; Hover-Zeiger und Squeeze-Klick mit dem Apple Pencil Pro
      (Hover ab M2-iPad)
    • TV-Ausgabe über USB-C oder AirPlay — der Amiga im Vollbild auf
      dem großen Bildschirm
    • Spielstände (Save States) mit automatischem Sichern
    • Bluetooth-Controller — einfach koppeln und spielen, mit
      CD32-Pad-Modus, Port-Zuordnung und Autofeuer
    • Hardware-Tastaturen, Mäuse und Trackpads werden unterstützt
    • Virtuelle Amiga-Tastatur, Ziffernblock, Funktionstasten und
      Joystick-Overlays
    • Disketten-Images (ADF/ADZ/DMS) und Festplatten-Images (HDF, RDB
      und plain) — einfach über die Dateien-App hinzufügen
    • Jeder Ordner aus der Dateien-App als Amiga-Festplatte, mit Lese- und
      Schreibzugriff
    • Internetzugang für Amiga-Software über die bsdsocket-Bibliothek
    • Benannte Maschinen-Konfigurationen speichern und umschalten
    • Startet sofort mit dem mitgelieferten quelloffenen
      AROS-Kickstart-Ersatz — ideal für Workbench und AmigaOS-Software;
      die meisten Original-Diskettenspiele brauchen ein echtes
      Kickstart-ROM

    EIGENES SYSTEM MITBRINGEN

    Amigo enthält kein Amiga-Betriebssystem, keine Spiele und keine
    urheberrechtlich geschützten ROMs. Wer eigene Kickstart-ROMs und
    AmigaOS besitzt (z. B. aus einer lizenzierten Distribution), kopiert
    sie über die Dateien-App in den Amigo-Ordner — für das authentische
    Erlebnis. Mit dem mitgelieferten AROS-ROM lässt sich ganz ohne eigene
    Amiga-Dateien loslegen, und viel Workbench-Software läuft damit. Es
    ist aber ein Ersatz und keine Kopie: Die meisten Original-
    Diskettenspiele sprechen die Hardware über das echte Kickstart an und
    starten damit nicht. Wer spielen möchte, legt ein Kickstart-ROM dazu.

    FREIE SOFTWARE

    Amigo ist kostenlos — ohne Werbung, Käufe oder Konten. Die App steht
    unter der GNU GPL v2; der vollständige Quellcode jeder
    veröffentlichten Version ist auf github.com/thomas-luebker/Amigo
    verfügbar.

    Basiert auf WinUAE von Toni Wilen; ursprüngliches UAE von Bernd
    Schmidt. Amiga ist eine Marke der Amiga Corporation. Diese App ist
    nicht mit dem Markeninhaber verbunden und wird von ihm nicht
    unterstützt.

### Neue Funktionen — 0.7.1 (de)

    • CD32-Konsole! Ein Tipp im neuen CD-ROM-Menü macht Amigo zum CD32 —
      CD32-Kickstart-ROM und CD-Images bereitstellen (CUE/BIN, CCD, MDS,
      NRG, ISO und platzsparendes CHD)
    • Ziehen per Touch: Tippen-dann-Ziehen oder Halten bis die Taste
      einrastet — Icons verschieben, auswählen, in Deluxe Paint zeichnen.
      Funktioniert auch mit Kickstart 1.3
    • Cursortasten tippen jetzt als Cursortasten — der emulierte Joystick
      belegt sie nur, solange das Joystick-Overlay sichtbar ist
    • Neuer Hilfe-Bildschirm im Zahnrad-Menü — jede Geste erklärt
    • Neue Tastatur-Option: klassisches durchscheinendes Overlay oder
      Bildschirm über der Tastatur (ideal im Hochformat) — plus
      Bildanpassung (Einpassen/Strecken)
    • Disketten- und Kickstart-Auswahl öffnet jetzt LHA-, LZX- und
      7z-Archive
    • Behoben: gekoppelter Controller reagierte nach Maschinen- oder
      Kickstart-Wechsel nicht mehr

### Neue Funktionen — 0.7.0 (de)

    • Amigo läuft jetzt auf dem iPhone! Quer- und Hochformat, mit
      iPhone-gerechter virtueller Tastatur
    • Bluetooth-Controller funktionieren jetzt — koppeln und spielen.
      Neues Controller-Menü mit CD32-Pad-Modus, Port-Zuordnung und
      Autofeuer
    • Neue CPU-Tempo-Einstellung: „Original“ taktet wie echte Hardware
      und schont den Akku deutlich — jetzt Standard für klassische
      Maschinen. „Maximum“ bleibt für Power-Setups
    • Disketten-Images und Kickstart-ROMs werden auch in Unterordnern
      gefunden — die eigene Bibliothek frei organisieren
    • Seltener Absturz beim Verlassen der App behoben
    • Startet der Emulator nach einer Maschinen-Änderung nicht mehr,
      wird die Änderung jetzt automatisch rückgängig gemacht

## URLs (App Store Connect fields)

    Privacy Policy URL:
      https://github.com/thomas-luebker/Amigo/blob/main/PRIVACY.md
    Support URL (live in ASC):
      http://amiga-imager.com
    Marketing URL (live in ASC):
      http://amiga-imager.com

    (Repo renamed to match the product 2026-08-14: github.com/
    thomas-luebker/Amigo; old iPadUAE URLs redirect. All require the
    repo to be PUBLIC.)

## Copyright (App Store Connect field)

    © 2026 Thomas Lübker. Based on WinUAE © Toni Wilen, UAE © Bernd Schmidt — GPL-2.

## Category / Rating

    Primary: Utilities (alt: Entertainment). Age rating: 4+.
    Privacy: no data collected. Export compliance: no encryption
    (ITSAppUsesNonExemptEncryption=NO already in the binary).

## Screenshots

    Required: 13" iPad class (2752×2064 landscape) — shoot on the 13" M4
    (native resolution matches exactly). 11" optional but we have the
    device (2388×1668).

    Shot list (landscape, gear menu closed unless noted):
    1. AmigaOS 3.2 Workbench RTG desktop, a few windows open — hero shot
    2. A game running (user-supplied, rights-safe: use an Aminet/PD title
       or AROS Workbench — do NOT screenshot commercial games)
    3. Virtual Amiga keyboard + a Shell window
    4. Gear menu open showing the control panel (toggles visible)
    5. Machine panel (CPU/RAM/RTG choices)
    6. Configurations panel with 2–3 saved setups

    Raw PNGs → docs/screenshots/raw/. Captioning/framing is scripted
    (scripts/make_screenshots.py) once raw shots exist. Existing composed
    screenshots in docs/screenshots/appstore/ say "Classic Amiga on your
    iPad" as a caption headline — should be regenerated to drop "iPad"
    from the caption text too before re-upload (cosmetic, not app
    metadata, but avoid any appearance of the same issue recurring).
