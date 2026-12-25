# Amigo — Feature Backlog

> Evidence and reasoning behind the 2026-08-19/21 investigations —
> upstream bugs, the hang diagnosis, the diagnostic tooling, the layout
> diagnostics, and the mistakes worth not repeating — are in
> [`FINDINGS-2026-08-19.md`](FINDINGS-2026-08-19.md). This file stays the
> working list.

Planning home: the Obsidian vault (see ../CLAUDE.md) —
`20 - Private/Retro Computing/Projects/Amigo.md` for Status + Next Actions, and
`Amigo/Roadmap & Open Questions.md` for the long form. Kept in sync manually;
this file is the repo-visible mirror.

## 0.8.1 — Duo follow-ups, branch `duo-followups` (2026-12-11, not merged)

Mirco tested 0.8.0 from the store on his iPhone Duo and asked for three things.

- [x] **Tabletop: every control below the fold.** With
  `foldLayout?.posture == .tabletop`, `OverlayRoot.tabletopControls` lays
  out a strip at the top of the lower pane (picture fit and keyboard
  toggles on the left, disk and gear on the right), using the same
  `FoldLayout.inputPane` geometry as `FoldInputPane`. The clusters expand
  sideways, the menu and the disk panel open downward over the keyboard,
  one at a time, and are capped to the pane. The F-key bar and the numpad
  move into the pane too, and `FoldInputPane.topReserve` keeps the keyboard
  clear of the strip. The tabletop copies register their own `tt-`
  interactive-area ids, so a posture change cannot delete the new copy's
  rect from the old one's `onDisappear`. Book, flat, iPhone and iPad keep
  the corner layout unchanged.
- [x] **Status bar hidden.** `OverlayHostingController` (the overlay
  window's root) overrides `prefersStatusBarHidden`. That window decides:
  overriding it alone hides the bar (simulator). Setting *Display › Show
  Status Bar*, UserDefaults `showStatusBar`, off by default. Layout line,
  status bar off → on: iPad Air 11" `safe=0,0 …2320` → `0,64 …2256` (the
  picture takes the freed 64 px); iPhone 17 and Duo inner display
  unchanged (`safe` top 186 / 246 px is the sensor housing, not the status
  bar). `prefersHomeIndicatorAutoHidden` is set there too, but the
  simulator showed the indicator in every variant, including SDL's own
  `SDL_IOS_HIDE_HOME_INDICATOR=1`: unverified until a device shows it.
- [x] **Power modes**: Original / 2× / Maximum, Low Power Mode hold,
  Display Sync next to the speed. Numbers under *Power modes*.
- [ ] Not checked: real Device Hub book/closed postures and the Duo outer
  display (no GUI control from the CLI session; tabletop was seen through
  Device Hub's posture, book/flat through `AMIGO_SIMULATED_FOLD`), and
  landscape on iPhone/iPad (no scripted rotation without Simulator.app).

## After 0.8.3 (2026-12-18, for 0.8.4; simulator only)

- [x] **Live Activities under the Duo's buttons** (Thomas's video, 0.8.3): iOS
  reports the column free as soon as it starts hiding the clock and the
  activities, but fades them for another ~0.25 s; the buttons jumped up into
  that. `OverlayState.setSideRail` waits 0.45 s and glides. Tested with a real Live
  Activity on the open Duo in landscape, status bar hidden and shown.
- [x] **Button axis**: iOS centres clock and activities 48 pt from the edge, the
  buttons sat at 42 pt. Same axis now (`SideRail.systemAxisOffset`).
- [x] **CRT scanlines only darkened the picture**: WinUAE's overlay alternates
  single *output* pixels, invisible at 460 ppi. `render_amiga_scanlines`
  (video_sdl.cpp) draws one soft gap per Amiga line: 4.3 px pitch closed and
  6.4 px open on the Duo, 7.9 px on the iPhone 17 upright (Stretch).
  Strengths unchanged (25/45/70 %): judge on a device.
- [x] **Fit/Fill glides** (Thomas's video: the picture jumped in one frame, the
  button faded for another 0.3 s). `animate_picture_zoom` (video_sdl.cpp) moves
  the drawn picture for 0.25 s on the button's curve; pointer mapping uses the
  final rectangle at once. Off with Reduce Motion, for automatic changes and
  when the window size changes. Debug hook `toggleZoom`.
- [x] **Picture and keyboard buttons dead after rotating the closed Duo** (Thomas,
  0.8.4 20261220; 0.8.3 has it too). When the side column changes sides,
  `RailRow` rebuilds the button, and the old copy's `onDisappear` removed the
  new copy's touch area. `InteractiveArea` now only removes its own entry.
  Tested with real taps over 8 rotations. Debug hook `logAreas`.
- [x] **Keyboard and disk buttons slid from the middle into the corner when the
  Duo unfolds** (Thomas, 2026-12-19; new in 0.8.4, from the Live Activities glide
  above). For a moment after unfolding iOS reports the lower 285 pt of the column
  as taken (log: `bottom 287`, then 0); `setSideRail` treated that like a
  fading clock: 0.45 s wait, 0.3 s glide. Now only space freed at the *top*
  glides. Duo simulator, recorded: buttons in place from the first visible
  frame; clock glide at launch still there. Not on a real Duo yet.
- [ ] Scanlines are not drawn on an external display (never were).

## Issue #10, Vweber73 (2026-12-20, for 0.8.4, builds 20261223/20261224)

Answered on GitHub. Checked with real touches (XCUITest, iPhone 17 simulator).

- [x] **Restarts emptied the floppy drives.** Inserting a disk never touches
  `default.uae`, and every machine change reloads that file. `ConfigStore.restart`
  now reads a one-off copy, `.restart.uae`, with the inserted disks. Not written
  to `default.uae`, or they would come back at every launch and boot before
  the hard drive. Still empty on purpose: loading a saved setup, an image handed
  over by Amiga Imager, the CD32.
- [x] **Slow RAM switch** (Machine). The key was never written, so WinUAE's 512 K
  default always applied. Existing setups and all presets keep the 512 K.
- [x] **Long press** on the keyboard and picture buttons also fired the tap
  (`HoldButton`).
- [x] **Blitter setting** (Machine, 020 and up; the 68000 stays fully
  cycle-exact): Normal / Cycle-exact / Immediate. **Normal now also writes
  `waiting_blits=automatic`**, which WinUAE's own presets set for every 020+
  machine and Amigo never wrote: before this, the CPU did not wait for a busy
  blitter, a likely cause of glitches like F/A-18 Interceptor's (Vweber73,
  reply 2026-12-22). Cycle-exact = `cycle_exact=memory` (blitter and memory
  accesses cycle-exact, CPU not; also forces `cpu_compatible`), slower.
  Immediate = `immediate_blits=true` and waiting off (WinUAE refuses both
  together). Key order in `writeMachine` matters: `cpu_cycle_exact=false`
  copies itself into `cpu_memory_cycle_exact`, and that one being false
  switches the blitter off. Checked 2026-12-23 in the iPhone 17 simulator with a temporary XCUITest
  (not kept): every mode writes the intended keys, WinUAE's log shows
  `memory-cycle-exact` for Cycle-exact and no fixup complaint. Not tried with
  a game yet.
- [x] **FPU choice on the 020 and 030**: None / 68881 / 68882, default as
  before (020 none, 030 68882); changing the CPU resets it. Checked the same
  way: `fpu_model=68881` written, the log says `FPU=68881`; on the A500 preset
  the FPU choice is gone and the Blitter setting is greyed out.
- [ ] Collision level: already full, no setting needed (Vweber73 agrees).
- [x] **Numpad covered the keyboard on iPhone** (Vweber73, 2026-12-22/23:
  iPhone 12, sideways). With the Amiga keyboard showing, the numpad is now
  part of its block (`OverlayRoot`): to the right at the same height when a
  key unit stays >= 28 pt (iPhone landscape, iPad), else above it,
  right-aligned (iPhone portrait). The free-floating numpad is only used
  without the keyboard and on the fold layouts. Also found: in iPhone
  landscape the long-press extras column ran off the top of the screen with
  the keyboard up (the numpad button was not reachable); on a compact height
  the extras of both quick buttons are now a row (`sideways`). Checked with
  XCUITest on the iPhone 17e simulator, landscape and portrait, build 20261224.
- [ ] Load-and-go WHDLoad (`.lha` in, HDF built on the fly), no date.

## Issue #4 (folders as drives) and #6 (RTG Accel), for 0.8.4 build 20261224

- [x] **Folder as a drive** (HoraceAndTheSpider, #4; promised for 0.8.0,
  built 2026-12-25). Hard Drives › *Add Folder as Drive…* opens a folder
  picker in HardDrives; any folder in Files works. Written as
  `filesystem2=rw,DHn:<Volume>:<path>,<bootpri>` (WinUAE's fsdb_unix does
  the rest). Volume = folder name; Workbench/Work/System/RAM get " Folder"
  appended (AmigaOS drops a second Work silently). bootpri 0 only if the
  folder has `S/Startup-Sequence`, else -128. Folders outside Amigo:
  security-scoped bookmark in UserDefaults `folderDriveBookmarks`, reopened
  in `ipaduae_heal_config_paths` before the core reads the config; a moved
  folder's path is rewritten in every config. DH numbers shared with HDFs;
  the Amiga Imager hand-off removes folders too (DH0 clash). Checked in the
  iPhone 17e simulator: AROS booted from the folder and wrote a file into
  it (inside Amigo and in On My iPhone), picker flow, eject, and relaunch.
  **The simulator does not enforce the sandbox: the bookmark path is
  unproven on a device.** Not tried: iCloud Drive files that are not
  downloaded, Dropbox and other providers (POSIX reads of dataless files).
  Remember the crash guard when testing: a relaunch within 30 s of the
  change restores the old config.
- [x] **RTG Accel switch removed** (#6). The core now accelerates only
  8-bit (`unix_rtg_accel_for` in `od-unix/rtg.cpp`, bytes per pixel == 1)
  and returns every >8-bit op to the Amiga's software path, which is what
  "off" did. Planar2Direct is always software. The app always enables it.
  Root cause of the >8-bit errors still open (item under Performance). Not
  checked on a hi-colour screen: the 3.2.3 RTG image is only in iCloud.

## Bluetooth mouse on iPhone (4★ AUS review, 2026-12-19, for 0.8.4)

- [x] **A mouse did not move the pointer on iPhone.** iPhone has no system pointer:
  GameController reports raw movement and buttons, which SDL passes on only in
  relative mode, and AssistiveTouch adds a finger touch to every click but
  never a position. Amigo captured the mouse only after a click inside the
  window, which cannot happen there. Now a connected mouse is captured on its
  own (`video_sdl.cpp`, "mouse on iPhone"), also moves the pointer in 1:1
  mode, AssistiveTouch's copy of a click is dropped, and a click on Amigo's own
  buttons does not click in the Amiga. iPad and Mac keep their path.
- [x] Mouse movement below one point was cut off on every device; now carried over.
- Checked with injected SDL events (`debug-mouse.txt`: `mouse`, `rel`, `rdown`,
  `rup`, `overlay`) on the Duo simulator, relative (AROS) and 1:1 (Kickstart 3.1).
- [ ] **Not tried with a real mouse on a real iPhone.** Open: does GameController
  report movement with AssistiveTouch off, does the touch arrive within 60 ms
  of the button, and does AssistiveTouch keep the right button for itself?
- [ ] iPad: does iOS honour SDL's pointer lock under the overlay window? Not checked.

## Duo side rail, Apple keyboard, setting notes: branch `duo-side-rail` (2026-12-18, in 0.8.3)

Simulator only (iOS 27.2: Duo, iPhone 17, iPad Air 11"); no device, no Release build.

- [x] **Controls in the side column on the Duo** (`SideRail.swift`): closed, and
  open in landscape, iOS reserves 84 pt beside the picture, and the HIG puts
  controls there. Gear and picture fit on top, keyboard and disks at the
  bottom, clear of the camera. Follows the insets of SDL's window, not a device check.
  Tabletop and open portrait keep their layout.
- [x] **Apple keyboard** (`SystemKeyboard.swift`): *Input & Overlays › Keyboard:
  Amiga / Apple*, Amiga by default. Extra key row: Esc, Tab, Ctrl, Alt, both
  Amiga keys, cursors, Del, Help, F1-F10. Characters go out as US key
  positions, so a guest with another keymap gets wrong symbols; characters not on
  a US keyboard (umlauts, euro) are dropped. Keys cannot be held, so it is no
  use for games.
- [x] **Backslash key**: sent $2B, which types nothing on the US keymap.
  Same constant as the Amiga keyboard's key; checked through the typing queue.
- [x] **Notes on every setting** in Display, Input, Machine and Controller.
  Also, existing captions were blank: `.secondary` text inside the panels'
  ScrollView is not drawn on iOS 27.2 (old build too). Now `Color.note`.
- [x] VoiceOver labels on all overlay buttons; main buttons have 44 pt targets.

Feedback on 20261218 from a real Duo (2026-12-18), in build 20261219:
- [x] **Picture under the rounded corner, uneven bottom margin.** iOS reserves
  34 pt below and 0 above on the Duo, and the safe area ignores corners. The
  app now passes the window's corner radii to the core (`effectiveRadius`,
  iOS 26+; inner 55 pt, outer 8 pt at the hinge and 59 pt opposite), which
  splits the 34 pt into 17/17 and moves the sides in just enough. Only with
  no top inset and 32 pt or more below, so iPhone 17 and iPad are unchanged.
- [x] **Fit / Fill button** instead of Fit / Stretch; Stretch stays in the menu
  and stays the default. Fill runs to the bottom edge (LED bar hidden) and
  crops: about 11 pt on the open Duo in landscape, but 40 % and more of the width in
  portrait. Above a keyboard Fill falls back to Fit.
- [x] **Status bar in the side column**: the existing switch already does it;
  the buttons move below the clock by themselves. Closed in landscape iOS
  shows none. Live Activities: see *After 0.8.3*.

HIG review, iPhone and iPad, open:
- [x] Long press on the keyboard button opens the extras *and* toggles the keyboard
  (picture fit: same code). Older bug. Fixed 2026-12-20, see issue #10.
- [ ] iPhone landscape with keyboard + joystick overflows: gear and fit leave
  the top, disk lands on the gear. Older bug. The unused 62 pt side margins could
  take the buttons, as on the Duo.
- [ ] Idle buttons fade to 18 % outside the rail; iPad pointer hover does not bring them back.
- [ ] Panel and key text does not fully follow Dynamic Type; some keys lack contrast over the picture.
- [ ] No Reduce Motion handling; iPad has no View menu for the overlay toggles.

## 0.8.3: stable build for Jan's stream on the iPhone Duo (next week)

Rule for this release: fixes only, nothing risky. Duo first. Widened by Thomas
on 2026-12-18: the `duo-side-rail` work above ships in 0.8.3 too.
- [ ] Disk-button crash (0.8.2): still no crash log (Organizer has
  nothing past 0.7.7 locally). Duo simulator stress (`stress.sh`): 240
  random overlay actions (disk panel, menu, keyboard, joystick, fold
  changes, disk inserts) over tabletop, tabletop, book and flat, no crash.
  Static read of `QuickDisk`: nothing that traps. **Organizer has no
  crash log for 0.8.2 at all** (Thomas, 2026-12-12), so iOS never
  uploaded one. From 0.8.3 the app keeps its own record: a signal handler
  writes signal, fault address and backtrace into `amigo-log.txt`, then
  re-raises; overlay actions (disk panel, menu, insert/eject, fold) are
  logged as `iPadUAE ui:` breadcrumbs, and the main image base is logged
  at start. After a crash: Files › Amigo › `amigo-log.prev.txt`, then
  `atos -o <0.8.3 dSYM>/Contents/Resources/DWARF/Amigo -l <image base>
  <frame addresses>`. Checked with a deliberate Swift trap (DEBUG hook
  `debugCrash`): breadcrumbs, signal 5 and the crashing function all in
  the log.
- [x] Issue #9 "NearlyECS": the ECS button wrote `chipset=ecs_agnus`
  (ECS Agnus + **OCS Denise**, `cfgfile.cpp` csmode), so the guest had no
  ECS Denise: identify says NearlyECS, and there are no Super-HiRes or
  Productivity modes. ECS now writes `chipset=ecs`; `ecs_agnus` (A500
  preset, old saves) shows as ECS and is kept until a chipset is picked.
  May also explain his missing backdrops; ask him to retest.
- [x] Audio: `475c1a3` from `fix/rtg-aspect-snatcher-findings` (23 ms
  chunks, two queued ahead after a dry run, "ran dry" log line) taken
  over. Only measured headless on the Mac so far: **listen on the Duo
  before 0.8.3 ships.** Helps jitter, not a guest running below 100 %.
- [ ] iPad menu bar over the picture: no API hides it (iOS 27.2 SDK
  checked). Captured mouse could use `prefersPointerLocked`, but iOS may
  ask the overlay window's controller, not SDL's; 1:1 mode can't avoid it
  at all. Not for 0.8.3 (iPhone has no menu bar).

## Mac input reports (Thomas, store 0.7.8 on macOS 27.3, 2026-12-12)

- [x] **A click in 1:1 mode lands at the pointer's previous position.**
  "Clicking one volume selects all three." WinUAE presses the emulated
  port button at once, while the absolute position reaches Intuition
  through the guest's mousehack task, so Workbench could see the press at
  the old position and the move after it as a drag (rubber band).
  Reproduced in the simulator with a DEBUG mouse script
  (`Documents/debug-mouse.txt` + `notifyutil -p
  de.amiga-imager.uae.debugMouse`; `build/duo-followups/trial.sh`): park
  the pointer, then move onto OctaMED's Cancel and click at once. Fix off:
  3/3 clicks hit the window under the *old* position. Fix: in 1:1 mode a
  press within two frames of a pointer move waits those two frames
  (150 ms fallback), and a release waits behind it
  (`video_sdl.cpp` `process_held_buttons`). Fix on: 3/3 hit Cancel.
  Same on Workbench (`trial-wb.sh`): pointer parked bottom right, then a
  click on RAM Disk: off, nothing selected; on, RAM Disk selected. Not
  yet tried on the Mac itself (needs a build run from Xcode there).
  **Touch taps had the same bug** (1:1 mode teleports and presses in the
  same instant): `trial-touch.sh`, 3/3 taps on Cancel landed at the old
  position. Mouse and finger now share `sync_button()` / `sync_cancel()`;
  a press a gesture takes back while still held never reaches the guest.
- [x] **Ctrl/Cmd+G and Ctrl/Cmd+Q never reached the Amiga.** Cmd is the
  Amiga key, so Amiga+G and Amiga+Q (and Ctrl+G, Ctrl+Q) were eaten as
  host shortcuts (grab release, quit). Now the grab release only fires
  while the mouse is captured, and there is no quit shortcut on iOS.
- [ ] **Return "sometimes" does nothing in IMP3.** No Return-specific
  path in Amigo; likeliest cause is the click race above (the click into
  the input field landed elsewhere, so the gadget was not active).
  Re-test with the fix.
- [ ] Other keys missing on the Mac: only `g` named so far. Plain `g`
  has no intercept; if it still fails without Ctrl/Cmd, log key events.

## 0.8.2 TestFlight feedback (Mirco, iPhone Duo, iOS 27.2.1)

- [ ] **Crash on tapping the disk button, "sometimes"** (crash submission
  2026-12-12 17:17 UTC, 0.8.2 20261211). **No crash log attached**: the
  API's `crashLog` relationship returns 404. The 4 s uptime and the
  466×678 pt screen (outer display) in the submission describe the
  session that *sent* the feedback, the relaunch after the crash, so they
  say nothing about the crash. Not reproduced: iPhone 17 simulator, 18
  launches toggling the disk panel 6× in the first 1.5–4 s (new DEBUG
  hook `notifyutil -p de.amiga-imager.uae.toggleDisk`), with and without
  ADFs present and a disk inserted. The hook skips the real tap
  (`PassthroughWindow.hitTest`, the button gesture), so that path is still
  open. Next: the symbolicated report from Xcode › Organizer › Crashes
  (0.8.2, 20261211), and from Mirco which display/posture, whether a disk
  was in the drive, and whether it crashed on opening the panel or on
  choosing a disk.
- [ ] **Joystick and fire button sit too close to the bottom edge in
  tabletop** (screenshot feedback 2026-12-11 on 0.8.1: "It's really better
  now"). He asks for a customizable controller layout: move and resize the
  stick and fire button, set their transparency, save the layout. Quick
  part: lift `FoldInputPane`'s joystick off the bottom edge in tabletop.
  The editor is a feature of its own; transparency already exists
  (Input & Overlays opacity).

## Issue #9 — custom OS 3.2.3 setup on the Duo (mfilos, 2026-12-12, unanswered)

ECS, 68040 + MMU, 64 MB, PAL 640×512 8 colours, no RTG (his A600 with an
040). Four reports, none investigated yet:
- [ ] Boot halts after LoadWB with **ReqAttack** running; fine once disabled.
- [ ] identify.library reports the chipset as **"NearlyECS"**, not ECS.
- [ ] **Workbench backdrops not shown** (they show in MultiView, in WinUAE
  and on his A600).
- [ ] **HippoPlayer sound a bit choppy.** Possibly the audio-queue
  starvation fixed on `fix/rtg-aspect-snatcher-findings` (still unmerged),
  or a 040+MMU guest running below 100 %.
He offers SnoopDOS/Scout reports.

## Issue #5 — portrait layout in landscape (2026-11-12): 0.7.8 bug, already fixed in 0.7.10

GitHub #5 (mbirth, 2026-11-10, iPad mini A20 Pro, version not stated):
after turning to landscape the picture keeps the portrait layout, the
bottom half and the LED bar are off screen.

- [x] **Reproduced, and it is the store build.** 0.7.8 (tag `v0.7.8`,
  built with Xcode 27.2) on an iPad mini (A20 Pro) simulator with
  iPadOS 27.2: rotate to landscape, switch to another app and back, and
  the picture is laid out 1512x2316 in the 2316x1512 window — the
  reporter's screenshot. Rotation alone is still fine; it breaks on the
  next re-layout (app switch here). Started in landscape it is wrong from
  the first frame, and landscape -> portrait gave a 708x3120 layout once.
- [x] **Cause: the SDL view-frame flip that `f9bc9db` removed.**
  `UIKit_ComputeViewFrame` swaps width and height when the deprecated
  `statusBarOrientation` disagrees with the window's shape. On iPadOS 27
  that value no longer follows the device, so every call made in
  landscape (launch, coming back to the foreground, keyboard update)
  hands SDL a portrait frame; the core then lays out for the size SDL
  reports. Same mechanism as Jan's squashed picture, a second trigger.
- [x] **0.7.10 (HEAD `b113861`, `sdl3-0002`) does not show it.** Same
  simulator, same steps: portrait -> landscape left -> app switch ->
  portrait -> app switch -> landscape right -> app switch, and start in
  landscape -> app switch -> portrait -> app switch. Every layout line
  matches the window (`out=2316x1512` / `out=1512x2316`), LED bar on
  screen in landscape. No code change was needed.
- **The OS matters, not only the SDK.** On an iPadOS 26.5 simulator
  (iPad mini A17 Pro) neither 0.7.8 nor 0.7.10 showed it with plain
  rotation (app switch not tried there). The 10-17 note blamed the
  iOS 27 SDK alone.
- **0.7.8 is public.** `itunes.apple.com/lookup?id=6792285150` answers
  version 0.7.8, released 2026-10-08. `APPSTORE.md` ("NOT public, the
  store still has 0.7.7") is wrong, so every store user on iPadOS 27
  can hit this until 0.7.10 ships. That makes 0.7.10 urgent.
- [ ] **Not tested:** a real iPad (M4 unavailable), Split View / Stage
  Manager resizing (no way to drive the window gestures headless; the
  removed flip only ever applied to a full-screen window), Fit mode and
  a real Workbench (runs were AROS, Stretch — the frame size is
  independent of both).
- [ ] Ship 0.7.10, then answer #5 (ask for the version to confirm 0.7.8).
  2026-12-05: build 20261018 uploaded 12-02, attached to the 0.7.10
  record, metadata pushed and read back, TestFlight "looks good"
  (Thomas). The review submission exists as a draft (READY_FOR_REVIEW)
  and still has to be sent. #5 gets its answer when 0.7.10 is live.
- How it was driven: Xcode 27 has no Simulator.app, so rotation came
  from a throwaway UI test setting `XCUIDevice.shared.orientation`;
  app switch with `simctl launch com.apple.Preferences` and back. The
  iOS 27.2 simulator runtime (8.3 GB) was downloaded for this.

## 0.7.7 — LIVE 2026-09-09 (submitted 09-08, build 20260908)

The onboarding release. Both recent 2★ reviews stopped at the same two
steps — a ROM imported but never selected, and an OCS-era floppy handed to
the default A1200 with fast RAM — so everything here says the same three
things where the user is standing. **No emulator-core change**;
`libuaecore.a` is the 08-25 build. Full notes: `APPSTORE.md` → *0.7.7*.

### In the build

- [x] **"Why won't it boot?"** — `BootCheck.swift`, read-only, from
  *Controls & Help* and the disk panel. ROM header and exec version,
  Cloanto `AMIROMTYPE1` + `rom.key`, ADF boot block and end-around-carry
  checksum, machine, mounted drives; findings by severity, Copy button.
  Logic verified against real Workbench disks and an A1200 3.2 ROM on the
  Mac. **Never run on a device** — the form sheet over
  `PassthroughWindow` (via `modalActive`, same as the document picker) is
  the untested part.
- [x] Help panel opens with *Getting started* and *Disk not booting?*.
- [x] Kickstart picker says when a ROM is present but AROS is still
  selected, and which preset suits games vs AGA.
- [x] `MediaImport` routes `rom.key` into Kickstarts; the ROM import
  notice says to select it.
- [x] `USER_GUIDE.md` rewritten; `QUICKSTART.md` published on GitHub and
  linked from README, user guide, tester guide.

### Around the release

- [x] What's New + promo pushed and read back (en/de).
- [x] **Description patched after submission** — `asc-push-metadata.py`
  does not send it, so the record inherited 0.7.6's text; the 09-07 AROS
  rewording was missing at submission. ASC accepts the PATCH in
  `WAITING_FOR_REVIEW`. Read back matches.
- [x] GitHub: README rewritten around the first start; repo
  description/homepage/topics; tags + Releases for 0.7.2, 0.7.5, 0.7.6
  (Latest), 0.7.7 (pre-release).
- [x] Chad's 4★ and Dethmuerte's 2★ answered (see *From App Store
  reviews*).
- [x] **All four critical reviews carry a published response as of
  2026-09-09** (Chad's 4★ and Dethmuerte's 2★ cleared moderation). Ratings
  unchanged: 22 across nine territories, 4.55★; US 3 @ 3.33 is the
  storefront to watch.
- [x] **Numbers at go-live** (sales through 09-08): 1,066 lifetime — iPad
  644 / iPhone 368 / Desktop 54; 0.7.6 at 232 installs, level with 0.6.5.
- [x] **Rollout day** (sales for 09-09, fetched 09-10): 16 new (DE 5, US 3,
  GB 3), **249 updates** — the 0.7.7 wave; 1,082 lifetime, iPad 648 /
  iPhone 380 / Desktop 54, 45 territories. New installs that day were 75 %
  iPhone. Ratings unchanged: 22 / 4.55★. LinkedIn reply posted 09-09.
- [x] **Run the boot-check sheet on the M4 iPad** — **done, Thomas
  2026-09-11.** It was the only part of 0.7.7 never exercised on a device;
  it has now run on one and works.
- [ ] **Fold the Description into `asc-push-metadata.py`** (unwrap
  paragraphs, bullets one per line, read back).
- [ ] **Next build number `20260909.1`** — a stray second upload took
  `20260909` (see `TESTFLIGHT.md`).
- [ ] de-DE keywords still without `cd32`/`gamepad` — undecided.
- [x] Live 2026-09-09: GitHub release v0.7.7 flipped to Latest, README
  version line updated.
- [x] **amiga-news.de follow-up submitted 2026-09-09** (DE + EN, HTML): the
  full since-launch story — iPhone, Mac, Vision Pro, controllers, CD32,
  multi-HDD, Pencil pressure, AHI, clipboard, iCloud, the fixes, then
  0.7.7's setup check and the Quick Start. Draft and submission record in
  the vault (`Tracking/`). Awaiting publication.

### Assessed today, not built

- The external improvement plan: `IMPROVEMENT-PLAN-REVIEW-2026-09-08.md`.
  Still worth taking from it, in order: a goal-first setup wizard over the
  existing presets (B1); a WHDLoad folder scan (B2); host folder as a
  volume (B3 — `fsdb_unix.cpp` is compiled in, only UI and a
  security-scoped bookmark are missing); integer scale for RTG (the core
  patch has the branch, unexposed).
- tvOS: mouse supported (`GCMouse` tvOS 14+, SDL3 14.1+); the tvOS SDL3 build
  is DONE on `feature/tvos` and AROS boots on the Apple TV simulator. The
  remaining blocker is the
  ingest path and an `appletvos` SDL3 build.

## 0.7.2 — SHIPPED (live 2026-08-19; confirmed READY_FOR_SALE 2026-08-21)

Released with de-DE fully populated — see APPSTORE.md for what went into
de-DE and why it could not be done on 0.7.1. Everything below under
"Done in 0.7.2" is live to users.

### Blocking — before submission (all cleared)

- [x] **Push the 0.7.2 What's New to ASC.** Done 2026-08-19, both
  locales. Promotional text now reads "New in 0.7.2" / "Neu in 0.7.2" —
  verified against ASC 2026-08-21, so the old "still says 0.7.1" note is
  no longer true.

### Done in 0.7.2

- [x] **Per-side shift keys — FIXED and hardware-verified 2026-08-18.**
  Merged from `fix/shift-keys` (branch can be deleted). Tested on the
  iPad Pro M4 with a physical keyboard, all four press/release orderings,
  `hw=1` throughout (GameController answering with real per-side state):

  | case | trace |
  |---|---|
  | L alone | `L1 R0 → L0 R0` |
  | R alone | `L0 R1 → L0 R0` |
  | L held, R tapped | `L1 R0 → L1 R1 → L1 R0` — left survives |
  | both, L released first | `L1 R1 → L0 R1 → L0 R0` — right survives |

  Rows 3 and 4 are the reported bug (holding one flipper while tapping
  the other). No phantom release, sides fully independent. Diagnostic
  `write_log` removed and the patch regenerated — only hunk offsets and
  the blob hash moved. **Closes the last r/amiga launch-thread item.**

  Worth knowing: the branch was correct all along and sat blocked for a
  month on a five-minute test. The `GCKeyboard` approach, the no-hardware
  fallback and the stuck-shift reconcile were all right as written.

- [x] **Menu restructure.** The main menu had reached 36 rows (four added
  by this release) and only worked because `ViewThatFits` drops it into a
  ScrollView. Display and Input & Overlays are now submenus; the main
  menu is 20 rows, 24 with DF2/DF3 enabled. (Warp was placed at the top
  level as a mid-load control, then removed entirely later the same day
  once measured — see "Quick wins" below.)

- [x] **Subtitle decided: "Classic Amiga Emulator."** ASC already held it;
  APPSTORE.md's "Classic Amiga computing" was the outlier and is gone.
  The German subtitle stays "Klassisches Amiga-Erlebnis" on purpose — a
  literal translation would repeat "Amiga Emulator" from the app name.

- [x] **de-DE screenshots.** Confirmed through the API: de-DE has zero
  screenshot sets, en-US has both required ones (APP_IPHONE_67,
  APP_IPAD_PRO_3GEN_129). Zero sets on a secondary locale is exactly the
  condition for Apple's fallback to the primary locale. The API cannot
  render the fallback, so the only remaining confirmation is visual in
  the ASC UI — or the submission itself.

### Regressions introduced and fixed on 2026-08-18

Both found by running on the device, both the same root mistake: code
whose job was to *read* the machine config wrote an inferred value back.

- [x] **DF1 silently disabled.** The shipped `default.uae` carries no
  `floppyNtype` lines, and in WinUAE absent means *default* — DF0 **and**
  DF1 — not disabled. `configuredFloppyDrives` parsed the text, read
  absent as `-1`, returned 1, and a `didSet` wrote `floppy1type=-1` back.
  Now reads `currprefs.floppyslots` through `ipaduae_floppy_drives()` and
  the `didSet` is gone. *Devices already carrying `floppy1type=-1` need
  one manual "+ DF1" to heal — a reinstall does not undo it.*
- [x] **RTG stopped activating.** The CRT toggle drove
  `gfx_filter_bilinear` across all three `gf[]` slots — including
  `GF_RTG` — on every launch. The card mapped fine ("Card 05: UAE RTG",
  16M Z3) but the guest stayed at `RTG=0/0`. Scanlines now touch only
  scanline fields. *Not bisected against the DF1 fix, so which of the two
  cured it is unconfirmed; the `gf[]` write is by far the likelier cause.*

### Bugs found on device 2026-08-18 (not yet fixed)

- [ ] **Clicks stop reaching the guest after pairing a controller.**
  **Still open — re-confirmed 2026-09-08** in the improvement-plan review as
  the top item. Note it is *not* the Pencil palm-rejection bug fixed in
  0.7.6: this report says mouse and trackpad clicks die too. Any fresh
  reproduction should be on a 0.7.6-or-later build, which has that fix. The
  cursor keeps moving; nothing is clickable, from *any* source — mouse,
  trackpad, Pencil, touch. Cleared by restarting the app; not persisted
  in the config.

  Instrumented `unix_input_mouse_button` on the device and captured the
  healthy state for comparison:

      iPadUAE click: btn=0 down tablet=1 mh_alive=52 \
        jport0=(id 200 mode 0) jport1=(id -1 mode 0) mouseactive=1

  `JSEM_MICE` is 200 (`include/inputdevice.h:355`), so port 0 is bound to
  mouse device 0 — correct — and clicks work. Note `tablet=1`: **1:1
  Mouse / mousehack is NOT the cause**, which was the leading theory
  until this trace killed it.

  **The controller hypothesis is DISPROVEN.** The console stayed attached
  across a re-pair and logged 176 clicks in both states:

      28 clicks   jport0=(id 200 mode 0)  jport1=(id -1  mode 0)   no pad
     148 clicks   jport0=(id 200 mode 0)  jport1=(id 100 mode 7)   pad on

  `JSEM_JOYS` = 100 and `JSEM_MODE_JOYSTICK_CD32` = 7, so that is the pad
  correctly on port 1 in CD32 mode — and **port 0 stayed bound to the
  mouse throughout, with 148 clicks delivered while the pad was
  attached**. `joystick_apply_controller_prefs` does *not* displace the
  mouse. Do not spend time there.

  So the trigger is still unknown. What is now excluded, each by
  measurement rather than argument: mousehack/1:1 Mouse (clicks work with
  `tablet=1`), the controller and its port routing (above), a missing
  `UIApplicationSupportsIndirectInputEvents` (present in the plist), and
  the Pencil hover recognizer driving the absolute path (it is
  `allowedTouchTypes = [.pencil]`, so a mouse cannot reach it).

  Still open as suspects: the `UIDropInteraction` added to SDL's root
  view for drag & drop (no mechanism, but it is on the view that handles
  input), and a stuck button state — if a button-down is delivered and
  its matching up is swallowed, the guest sees the button held forever
  and every later click is a no-op. The latter fits "cleared by a
  restart" better than anything else and has precedent in this codebase
  (the FINGER_CANCELED stuck-touch class).

  Next time it happens, catch it live: the diagnostic is a single
  `write_log` in `unix_input_mouse_button` (see this entry's trace
  format). If `btn=0 down` appears with no matching `up`, that is the
  answer.

- [x] **Display stays stale after a WHDLoad title exits back to RTG —
  DOES NOT REPRODUCE (2026-08-19).** Retested with Turrican 2 AGA on the
  current build: exits cleanly and repaints. Most likely never an RTG
  re-init fault at all but warp's `gfx_framerate = 10` frame skip — see
  the warp entry. Reopen if it recurs, and check whether warp is involved
  before looking at the RTG path.

  *Original report:*
  Reported from the amimcp session: launched Turrican 2 AGA (native AGA,
  kills the OS) in the guest; after F10 the iPad's picture stayed frozen
  while the guest was demonstrably fine — clean 1280x720 screen grabs,
  CPU 0%, clock ticking, windows opening. So the emulator is running and
  Amigo is not repainting. Look at the RTG re-init path on the native-AGA
  → RTG transition.

### Candidates — undecided

- [x] **Pro Controller in Project X — CLOSED 2026-08-19, the report was
  stale.** u/Working_Ladder_51 reported it while **0.6.5** was the only
  downloadable build, and Bluetooth controller support did not arrive
  until 0.7.0. Thomas's own correction in that thread says so explicitly:
  "Bluetooth controller support is new in 0.7.0, which is still in App
  Store review, so it's not in the version you can download today
  (0.6.5)." So the pad was not working in *anything* at that point —
  Project X is simply what he happened to test it in.

  Nothing was ever game-specific, and three later confirmations back that
  up: a PS4 pad in Pang (u/NeilDeWheel), a BT pad in CD32 layout in the
  Turrican 2 AGA Remake, and the routing code having no game-specific
  path at all. Reopen only if someone reports it on 0.7.1 or later.



### Explicitly not in 0.7.2 unless decided otherwise

- Vision Pro "Designed for iPad" — verify on the visionOS sim first (see
  below). A broken compat-mode experience earns 1-star reviews that are
  hard to undo.

### iCloud — in 0.7.2 after all

The blocker recorded on `feature/icloud-sync` ("team profile lacks the
iCloud capability/container, needs a one-time Xcode GUI Run") **no longer
applies**: a Release build for `generic/platform=iOS` with
`-allowProvisioningUpdates` resolves a profile that already carries
`iCloud.de.amiga-imager.uae`, and `codesign -d --entitlements` confirms
the container plus CloudDocuments in the signed app. No GUI step needed.

Landed on main, superseding that branch (which was stale — it still
carried the pre-rename `iPadUAE-Info.plist` / `iPadUAE.entitlements` and
was configs-only). `feature/icloud-sync` can be deleted.

Scope: `Configuration/*.uae` and `SaveStates/*.uss` always; disk images,
hard drives and ROMs opt-in and **off by default** — HDFs run to hundreds
of megabytes and would quietly fill a free iCloud tier. Any file the
running config mentions is skipped in both directions, so a mounted image
is never raced against mid-write. All access goes through
`NSFileCoordinator`. The container is user-visible in Files as "Amigo".

- [x] **Verified on the iPad Pro M4 (2026-08-18).** Container resolves at
  `/private/var/mobile/Library/Mobile Documents/iCloud~de~amiga-imager~uae`,
  the first pass pushes, later passes report "Up to date" — idempotent.
  Note the first-ever `url(forUbiquityContainerIdentifier:)` call takes
  ~25 s, so an early log check reads as a failure when it is not.
- [x] **Second device: iCloud confirmed working, Thomas 2026-09-11.**
  From use rather than a structured pass, which for cross-device sync is
  most of the test. Issue #3 ("iCloud sync is not working") is now stale
  and wants closing by a human, not an agent.
  - [ ] Still unwatched: the *first* sync with media enabled on a large
    HardDrives folder — the slow, expensive case rather than the
    correctness one.
- [ ] **Mount exclusion is safe but awkward.** The most valuable thing to
  sync is usually the Workbench HDF that is currently mounted — exactly
  the file that is skipped. "Unmount to sync" is a workaround, not an
  answer. Doing better means quiescing the emulator and flushing before
  the copy. Scope it separately if media sync is to be more than
  "CDs, ROMs and unmounted disks".

## Apple Pencil pressure — `feature/pencil-pressure` (started 2026-08-24)

From Chad Essley (artist on *Jake and Peppy*, Apollo V4), by email: the
Pencil works in TVPaint but the pointer is offset unless 1:1 is on, and
then clicking misbehaves — and the dream is pressure-sensitive painting
on a tablet Amiga.

**What the port was actually missing.** WinUAE has carried the guest-side
half of this for years and the Unix port never wired it up:

- `tabletlibrary.cpp` — the boot ROM offers the guest a **`tablet.library`**
  serving position, proximity, buttons and `TABLETA_Pressure`. It was
  Windows-only (`WITH_TABLETLIBRARY` defined solely in
  `od-win32/sysconfig.h:108`) and not in `WINUAE_CORE_SOURCES` at all.
- `filesys.asm:2932` — the mousehack driver can also post
  `IESUBCLASS_NEWTABLET` input events carrying pressure, gated on
  `input_tablet == TABLET_REAL` and on `is_tablet()`, which od-unix stubs
  to `0` (`od-unix/input.cpp:1533`).
- Both are fed by `inputdevice_tablet()` / `tabletlib_tablet()`, whose
  only caller in the tree is `od-win32/dinput.cpp:694`.

**Why tablet.library and not the input events:** upstream's own changelog
says *"Deluxe Paint requires it for pressure support"* (line 13527).
That settles which interface DPaint opens.

**Done on the branch:**

- [x] `WINUAE_UNIX_WITH_TABLETLIBRARY` (default ON) compiles
  `tabletlibrary.cpp` into the iOS core.
- [x] `ipaduae_pen_tablet()` in `core-ios/ios_glue.cpp` feeds it; hover
  supplies proximity + position at zero pressure, the touch layer
  supplies tip pressure (`pen_feed_from_finger` / `pen_end_stroke` in
  `od-unix/video_sdl.cpp`).
- [x] **Pressure scaling.** `tabletlibrary.cpp` encodes pressure as
  `pressure << 15` into the signed 32-bit tag, so full scale is `0xFFFF`
  — we feed 0..65535. The Windows path passes raw device units instead
  (a Wacom reports 0..1023), which lands at **1.5% of full scale**. That
  is the most likely reason for upstream's note at changelog line 8154:
  *"dpaint5 does not seem to do anything with pressure data. It reads
  pressure tag contents but nothing seems to happen."* Untested claim —
  it is the first thing to check on device.
- [x] `tablet_library=true` written into the config (seeded for existing
  setups in `ipaduae_heal_config_paths`), *Pencil Pressure* toggle in
  the gear menu. Installed by the boot ROM at reset, so unlike 1:1 Mouse
  it needs a restart.

**Serial Wacom tablet — done on the same branch (2026-08-24).**

TVPaint does not open `tablet.library` and never will: its tablet support
is built into the application and talks to a serial tablet directly, from
the menu it shows on a right-click at launch. The people who actually ran
it did so with Wacom UD/UltraPad units — an A4000 with a **UD-0806** and
an A1200 with an **UltraPad A5** are both on record in the TVPaint forum
thread, which turns out to be Chad's own from 2019. Those are Protocol IV
tablets. So the answer for TVPaint is not a driver: it is to *be* the
tablet.

`core-ios/wacom_serial.cpp` is a Wacom Protocol IV device on the emulated
serial port, selected with `serial_port=WACOM_TABLET` (parsed at
`od-unix/config.cpp:407`, which sets `sername` and `use_serial` together).
It is a device, not a byte generator — it answers `~#`, `~C` and `~R`,
honours `ST`/`SP`/`PH`, and only then streams 7-byte packets.

Hooks in `od-unix/serial.cpp`, all guarded to iOS, following the shape
upstream already established for `LOOPBACK_SERIAL`:

| hook | what it does |
|---|---|
| `serial_open()` | recognises the device name |
| `serial_read_byte()` / `readseravail()` | receive from the tablet |
| `writeser()` | guest bytes become tablet commands |
| `serial_readstatus()` | reports DSR/CAR/CTS, as loopback does |
| `serial_hsynchandler()` | one scanline of baud-rate credit |

**Pacing matters more than it looks.** `checkreceive_serial()` runs per
scanline (~15.6 kHz), so an unmetered buffer would deliver a whole packet
between two scanlines and overrun a driver expecting 9600 baud. Credit
accrues from the baud the guest programmed into SERPER, spent one byte at
a time, with a 32-byte burst bucket.

**Tested without an Amiga.** `scripts/test-wacom-serial.sh` compiles the
device against stub headers, drives the full Protocol IV handshake and
decodes its own packets back — 31 checks covering framing, coordinate and
pressure round-trip, proximity, buttons, `ST`/`SP` gating and baud pacing
at 9600 and 19200. All pass. It also pinned the burst bucket: the measured
overshoot is exactly 32 bytes.

Unverified and marked as such in the source: the exact `~#`/`~R` reply
text, and the Y origin corner (Wacom digitizers historically count Y up
from the bottom; `WACOM_Y_DOWN` is the one line to flip if TVPaint draws
mirrored).

**Bonus:** with a serial Wacom present, the real Amiga drivers —
PenPartner, Tableau Pro, FormAldiHyd, AccuPoint — work inside Amigo too
and feed the genuine `tablet.library`, rather than the boot ROM's
stand-in.

**End-to-end test in the Simulator — the tablet reaches AmigaOS (2026-08-25).**

`scripts/test-tablet-simulator.sh` boots a bootable 8 MB test disk
(`scripts/build-guest-tests.sh`) whose Startup-Sequence runs a 68k probe,
`core-ios/tests/guest/sertest.c`, with `AMIGO_TABLET_SELFTEST=1` so the
tablet moves its own pen. No Pencil, no device, no human.

**Result: the Amiga sees the tablet.** The probe read the model string and
the coordinate range off the wire, and in one run decoded a live packet
stream — `x= 6689 y= 3112 pressure= 81 prox=1 tip=1` climbing smoothly
with monotonic pressure (`build/tests/tablet-test7.png`). That is a real
AmigaOS program reading a Wacom Protocol IV tablet through Amigo's
emulated serial port.

**Four real bugs, none of them in the protocol.** Every one was invisible
to the Mac-side unit test and would have been invisible to reasoning:

1. **`serial_port=` is not a config key — `unix.serial_port=` is.** Target
   options only reach `target_parse_option()` when they carry the
   `TARGET_NAME.` prefix (`cfgfile.cpp:3543`), and TARGET_NAME is "unix".
   Written without it the core logs "unknown config entry" and the port
   silently stays closed. `ConfigStore.setSerialTablet` was wrong and is
   fixed.
2. **The TBE interrupt was never raised.** `SERDATR` reports TBE and TSRE,
   but AmigaOS's serial.device is interrupt-driven: it hands a byte to
   SERDAT and waits for `INTB_TBE`. Nothing in the port ever raised it, so
   **every `CMD_WRITE` from the guest blocked forever in DoIO**. The old
   UAE `serial.cpp` at the repo root does `intreq |= 1` right there; the
   Unix port lost it. Fixed in `od-unix/serial.cpp` — this affects any
   Amiga program that writes to the serial port, not just the tablet.
3. **Every transmitted byte was doubled.** SERDAT emitted a `0xa8|bit`
   prefix whenever SERDAT bit 8 was set, to convey a ninth data bit — but
   AmigaOS sets that bit as the *stop bit* on ordinary 8N1 writes, so the
   host saw `a9` before every byte. The guest's commands arrived as
   `"\xa9S\xa9T\xa9"`. Now gated on 9-bit mode (SERPER bit 15).
4. **The RDB boot flag is not the default.** `rdb-build --part "DH0:DOS3"`
   produces a partition that mounts, reads and never boots — `Flags:
   00000000`, insert-disk screen. It is the fourth field: `DH0:DOS3::1`.
   Worth carrying into the `amiga-disk` skill.

Also learned, and worth keeping: **`serial.device` is not in the Kickstart
ROM.** A bare boot disk has nine devices and serial is not among them —
it lives in `DEVS:`. `build-guest-tests.sh` borrows one from a system
image rather than committing Amiga OS files here.

> **Xcode will not relink when only `libuaecore.a` changed.** The static
> library is not in its dependency graph, so `xcodebuild` reports BUILD
> SUCCEEDED and installs a stale binary — which cost an hour of chasing a
> bug that was already fixed. Touch a Swift source, or delete DerivedData,
> whenever the core changes. Verify with
> `strings Amigo.app/Amigo.debug.dylib | grep "virtual Wacom"` (debug
> builds put the code in `Amigo.debug.dylib`, not the 37 KB launcher).

**Both halves proven on AmigaOS (2026-08-25).** `TabTest`
(`core-ios/tests/guest/tabtest.c`) opens `tablet.library`, calls
`AllocTablet`/`DoTablet` and reads the tag list; `SerTest` drives the
serial Wacom. One run shows both:

    [11] x= 2107/ 4095 y= 2048/ 4095 pressure= 2084831232 ( 97%)
    TabTest: pressure reached the Amiga side
    [ 150] x= 5863 y= 3810 pressure=216 prox=1 tip=1

- **tablet.library carries pressure at 97% of full scale.** That is the
  scaling fix confirmed from the Amiga side: raw device units, as the
  Windows path feeds, would arrive at ~1.5% — indistinguishable from
  "barely touching", and the likeliest reason for upstream's note that
  dpaint5 "does not seem to do anything with pressure data".
- **Sustained serial streaming works** — 150+ packets, coordinates
  tracking, pressure climbing. The earlier stall was the probe's own
  serial IO: one IORequest shared between a queued read and writes,
  byte-at-a-time reads, and `io_RBufLen` left at 0. A driver does none of
  those. Nothing in the device changed.
- The self-test sweep now feeds `ipaduae_pen_tablet()` rather than the
  serial device directly, so one sample fans out to both consumers
  exactly as a Pencil sample does — which is why both pressure curves
  move together above.

**TVPaint drives the virtual tablet on the iPad (2026-08-25).** Installed
TVPaint 3.59 — released free by TVPaint Développement in 1999 — on the M4
iPad next to the Pencil tablet, and drove the guest through amiagent (the
Amigo guest is a fleet node; token `a4000` from `S:StartAmiagent`).

**It works.** TVPaint initialises the tablet, asks for pressure, consumes
our packets and draws from them — 19,000 packets, 0 dropped, buffer
empty, i.e. the guest drains the stream as fast as it is produced. The
strokes on its canvas came from the self-test sweep: no human, no Pencil.

**The find that mattered: TVPaint never sends `ST`.** Its init sequence,
read off the wire, is

    SR · AS1 · LA2 · IT4 · IC1 · SU0 · AS1 · PH1

`SR` is stream mode and is what starts the flow; `PH1` turns pressure on.
The device honoured only `ST` (which is what the linuxwacom notes
document), so it sat initialised, in pressure mode, and **silent** —
indistinguishable from no tablet at all. Fixed: `SR` starts the stream
too, and the unit test now drives TVPaint's real sequence.

Other things learned on the way:

- **The tablet is chosen in `ENV:/ENVARC:TVPaint.config`**, not by the
  right-click-at-launch menu (that gesture could not be reproduced — see
  below). The file is a 248-byte IFF `FORM TVP2`; the `ULONG` at **0x18**
  is the tablet type, `0x1c`/`0x20` are screen width/height, and the
  device name string sits at 0x2c. Type `0` is "None", which is why
  TVPaint ignored the port. The list order is `None, Summa A4, Summa A3,
  Wacom A5, Wacom A5 Pressure, …` so **4 = Wacom A5 Pressure**.
- **The manual settles the protocol question**: §1.4.1 says TVPaint
  supports "Wacom (A5, A4, A4Plus, A3, A3Plus, Artpad) and ZPen" — all
  Protocol IV. The binary carries the same list as menu strings.
- **amiagent cannot produce a hardware button press.** It injects at the
  input.device level; Amigo's own Pencil/touch right-click goes through
  `unix_input_mouse_button` → `setmousebuttonstate()`, the emulated
  hardware bits. A program polling the buttons at startup — like
  TVPaint's tablet menu — sees the latter and never the former.

**Still open — coordinate calibration.** TVPaint never asks `~C`, so it
must assume a fixed range per model. Our 10160 x 7620 does not land where
expected: the sweep drew two legs and then pegged at the right edge. Next
step is to try the other model entries (A4+, A3) or match the range the
A5 entry assumes. Pressure-to-width is also unconfirmed — the default
brush may not be pressure-sensitive.

**tablet.library confirmed with a real Pencil on the iPad (2026-08-25).**
`TabTest` on the M4 iPad, drawing with an actual Apple Pencil:

    [129] x= 1961/ 4095 y= 2674/ 4095 pressure= 1787002880 ( 83%)
    [131] x= 1365/ 4095 y= 3077/ 4095 pressure= 1484718080 ( 69%)
    [133] x= 1207/ 4095 y= 3508/ 4095 pressure= 1159823360 ( 54%)
    TabTest: pressure reached the Amiga side

Pressure reaches AmigaOS through `tablet.library` at up to **83% of full
scale**, tracking how hard the pen is pressed. That is the Deluxe Paint
route proven end to end on real hardware — the question this branch
started from.

**And it found a bug the synthetic sweep could not.** Every other sample
read zero: `41% · 0% · 83% · 0% · 69% · 0%`. The hover path fed the tablet
a zero-pressure sample unconditionally, and on M-series hardware the hover
recognizer keeps firing *while the tip is in contact* — so hover zeros
interleaved with real samples and half the readings were flat. A paint
program would see pressure chattering to nothing on every other poll.
Fixed: `unix_input_pen_stroke_active` is set by the touch layer while the
tip is down, and the hover feed skips the tablet for its duration. The
self-test sweep has no hover, which is exactly why it never showed this —
a reminder of what synthetic input cannot cover.

**Both routes confirmed with a real Apple Pencil (2026-08-25, M4 iPad).**

    TabTest: [129] pressure= 1787002880 ( 83%)   → tablet.library, DPaint's route
    TabTest: pressure reached the Amiga side
    SerTest: [  5] x= 4726 y= 3895 pressure= 20 prox=1 tip=1   → serial Wacom, TVPaint's route

A Wacom Protocol IV packet built from Pencil force, carried over the
emulated serial port, decoded by an AmigaOS program — and the same force
reaching `tablet.library` at up to 83% of full scale. The two interfaces
this branch set out to feed are both live on real hardware.

**The palm rejection was eating every Pencil stroke.** `FINGER_DOWN`
rejected any touch that arrived while the Pencil hovered — including the
Pencil's own tip. On M-series hardware the hover recognizer's `.ended`
routinely lands *after* SDL delivers the touch, so the tip's contact was
swallowed whole: tap, motion and lift. Measured before the fix: **303
touch events carrying Pencil pressure, zero recognised strokes.** After:
strokes recognised immediately and packets flowing. A touch that reports
analogue force is the Pencil — no finger does — so that case now cancels
hover instead of rejecting the touch. This is very likely the
"doesn't click properly, or always stays clicked" in the report that
started this work.

**Calibration solved — pick "Wacom A4+ Pressure", not A5 (2026-08-25).**
TVPaint never sends `~C`, so our answer to it is ignored: it assumes a
coordinate range per model. With the A5 entry our 10160 x 7620 ran off
the end of what it expected, the pointer pegged at the edge, and ink
landed far from the pen — which reads as "the Pencil does not work at
all". Switching the type to **6 = Wacom A4+ Pressure** (an A4 being about
twice an A5) tracks correctly. Confirmed by the user on device.

That pairing is now a documented constraint: `WACOM_MAX_X/Y` in
`core-ios/wacom_serial.cpp` and the TVPaint model entry have to agree.
Setup guidance for anyone running TVPaint under Amigo: set Type to
**Wacom A4+ Pressure**.

**Still thin:** that run produced only 7 packets before the probe gave up,
because the drawing was brief. The path is proven; sustained throughput
and latency under a real continuous stroke are not yet characterised.

**Pressure-to-width: arrives, but the default TVPaint tool ignores it
(2026-08-25).** The self-test sweep was replaced with a *pressure ladder*
— eight left-to-right strokes at identical speed, each one eighth more
pressure than the last, tip lifted between them. Constant speed is the
whole point: TVPaint's brushes respond to pen speed as well as pressure,
so a freehand scribble cannot separate the two, and a hand-drawn test
showing thick and thin strokes proves nothing.

Re-run with the tools named as pressure-sensitive, selected through
TVPaint's own ARexx port (`rexx_TVPaint` — it does have one;
`tv_version` answers "Tecsoft Video Paint 3.59 us", and `tv_clear`,
`tv_pen`, `tv_chalk` all work, which makes this repeatable without
clicking anything):

- **`tv_pen`** — five rungs, identical width.
- **`tv_chalk`** — the lowest-pressure rung came out visibly sparser than
  the rest. So *something* is responding to pressure — density, not width.

Two hypotheses remain, and they are distinguishable:

1. TVPaint needs pressure→size enabling. `tv_pressureprofile` exists as a
   command and returns empty when called bare; its arguments are in the
   User's Guide, which we do not have (only *Getting Started* shipped in
   the free download). There is also a "Sensitivity" string in the binary.
2. Our pressure encoding is not what TVPaint decodes — byte 6 as
   `0x40 | (p >> 2)` plus the two extra bits may not match its reader.
   The chalk density difference argues against this, but weakly.

Cheap next test: run the ladder with every rung at maximum pressure, then
again at minimum, and compare chalk density. If the two are
indistinguishable, it is hypothesis 2 and the packet layout needs work;
if they differ, it is hypothesis 1 and the fix is a TVPaint setting.

**DPaint would settle it faster** and is the better demo anyway —
upstream says it is the `tablet.library` consumer, and that path already
measured 83% of full scale. It is not installed in the 8 GB system image
or anywhere else on this Mac.

Original result for the record: **the rungs came out uniform width.** Pressure demonstrably
reaches TVPaint (the wire log shows `PH1` and the packets carry it), so
this is the brush, not the transport — the manual says the pen, chalk and
airbrush are the pressure-sensitive tools, and the default tool evidently
is not one of them. Next step is a TVPaint UI matter: select a
pressure-sensitive brush and re-run the ladder. No code change implied.

A caution for whoever does that: `screenshot()`'s `pixels` buffer did not
index as `y * width + x` in the obvious way — a column scan produced
1-pixel runs 3 pixels apart where the rendered frame plainly shows solid
lines 55 apart. Do not measure stroke widths from it without first
working out the real stride; the rendered PNG is trustworthy, that
indexing is not.

**TVPaint reads our pressure — settled 2026-08-25.** The deciding
experiment: the same ladder, same chalk tool, same constant speed, run
twice with every rung pinned to one pressure via
`AMIGO_TABLET_FORCE=<percent>`.

    100%  → five dense chalk rungs, one of them solid
     10%  → blank canvas, nothing laid down at all
            (8000 packets emitted, 0 dropped, buffer empty —
             TVPaint consumed every one of them)

So the guest decodes the pressure bits correctly and acts on them: at 10%
the chalk stays below its own threshold and lays down nothing. That kills
the encoding hypothesis. **Pressure works in TVPaint through Amigo.**

What is *not* demonstrated is stroke **width** varying with pressure —
neither `tv_pen` nor `tv_chalk` changed width across the ramp. On the
evidence that is a TVPaint tool/profile matter (`tv_pressureprofile`,
"Sensitivity" — both in the binary, both documented in the User's Guide
that was not in the free download), not a transport problem. Density
responds; width may need the right tool or profile.

**Pressure-to-width: Chad has told us where the setting is (2026-08-26).**
From his reply, and he beta-tests for TVPaint, so this is close to
authoritative:

> If you make a right click on the pen tool, you will see settings for
> pressure to play with there. They are backward to begin if I remember
> correctly. I set it to 0 and 4, or 1 and 5, something like this. It
> will be reversed at first, 3 and 0 or something like that.

So it is a **right-click on the pen tool** — not the gear panel, not a
tooltype — and there are two numbers whose defaults are **inverted**,
which would explain a ladder that showed no width change at all: with a
reversed profile, more pressure asks for *less* width.

To try when the iPad is reachable: right-click the pen tool in the
toolbox, screenshot the panel, set the pair to `0 4` (or `1 5`), then
re-run `AMIGO_TABLET_SELFTEST=1` with the pressure ladder. Injected
clicks do not position TVPaint's pointer while the tablet is live, so
either set the tablet type to 0 first, or drive it through
`rexx_TVPaint` — `tv_pressureprofile` is very likely this same pair.

**Open — needs the device:**

- [x] **Does SDL report Pencil pressure at all on iOS? YES — settled on
  device 2026-08-25.** The log from a real Pencil session on the M4 iPad
  carries analogue force on ordinary finger events —
  `pressure=0.080 … 0.135 … 0.209 … 0.310`, continuously varying, never
  the flat 1.0 a finger reports — and the detection fired four times:
  `iPadUAE pen: stroke start pressure=0.080`. So `event.tfinger.pressure`
  is real on iOS, `touch_pressure_is_pen()` identifies the Pencil
  correctly, and **the UIKit `UITouch.force` fallback is not needed**.
  (Values topped out around 0.31 in that session — light drawing, not a
  ceiling; worth re-checking with a hard press before assuming the scale
  reaches 1.0.)

- [x] ~~Does SDL report Pencil pressure at all on iOS?~~ (superseded) The feed keys
  off `event.tfinger.pressure` being strictly between 0 and 1
  (`touch_pressure_is_pen`). If iOS flattens finger and Pencil to the
  same value, the fallback is a UIKit-side `UITouch.force` feed from a
  passive recognizer in `PencilSupport.swift`. The existing `iPadUAE
  finger:` diag lines already print pressure — one Pencil session with a
  log answers this. New `iPadUAE pen: stroke start` line marks detection.
- [ ] Test in DPaint. **Only the DPaint run is outstanding** — the `<< 15`
  scaling half is already answered above: TabTest read 97% of full range
  through `tablet.library`, and a real Pencil reached 83%. The blocker is
  that DPaint is not installed on this Mac or in the 8 GB system image.
- [x] **Which tablet TVPaint's launch menu lists — ANSWERED.** The manual
  §1.4.1 and the binary's own strings list Protocol IV models only; the
  working entry is type 6, *Wacom A4+ Pressure*, confirmed on device and
  shipped as user guidance in 0.7.6's notes. The original reasoning, kept
  because it is how the answer was reached: Protocol IV
  is the educated bet from what people ran, but UD tablets also speak the
  older Wacom II-S, and a 1995 program may target that — or the menu may
  offer SummaSketch/Kurta instead. One photo of that right-click menu
  from Chad settles it; the II-S variant would be a second packet format
  in the same device, not a rewrite.
- [x] **Chad's Pencil clicks in 1:1 mode — FIXED in 0.7.6.** `FINGER_DOWN`
  now cancels hover for a touch reporting analogue force instead of
  palm-rejecting it (`vendor/WinUAE/od-unix/video_sdl.cpp:2516`). Measured
  on device as 303 touches carrying Pencil pressure and not one recognised
  stroke; strokes land immediately after. Shipped in 0.7.6's notes, and
  `docs/BACKLOG.md` already records "0.7.6 fixed every line of it".
  The original diagnosis: it is a
  separate bug: `FINGER_DOWN` palm-rejects the whole touch when
  `unix_input_pen_hover_active` is set, and nothing guarantees the hover
  recognizer reaches `.ended` before SDL delivers the tip's touch.

## 0.7.5 — on TestFlight (build 20260824, 2026-08-21)

- [x] **RTG silently dies at 32 MB — option removed and existing configs
  repaired (2026-08-21).** Setting *Machine → RTG Graphics Card* to
  **32 MB** kills RTG completely. The emulator builds the board fine —
  `Card 5: Z3 0x48000000 32M IO RTG RAM` — but Picasso96 then refuses it
  and the guest reports:

      P96: Could not create graphics board context for 'Uaegfx'

  At 16 MB it returns immediately: `uaegfx.card 3.4 init`, `RTG host mode
  list: 12 modes`, `RTG=1/1`. Single-variable result — `gfxcard_size` was
  the **only** line differing from `.last-good.uae`.

  **Why it was a nasty trap:** the machine still boots, so
  `recoverFromCrashedChange()` never fires. The user just loses their
  screen with no message and no obvious way back, and this has been
  shipping since the picker existed.

  Fix: 32 MB removed from the picker, and `rtgMB` clamped to
  `maxRTGMegabytes = 16` **on read as well as write**, so a config
  already sitting at 32 is repaired on next launch instead of obeyed.

  Root cause inside P96 not chased — the size flows through
  `PSSO_BoardInfo_MemorySize` and this port's own uaegfx.card in
  `od-unix/rtg.cpp`. Only worth revisiting if someone needs >16 MB.

  > **Diagnosed with amiagent against the iPad's *emulated* Amiga** —
  > `ipad-4.local:7846`, token `a4000`. The host log showed only an
  > *absence* of uaegfx lines; the guest gave the exact error string in
  > two minutes. Reach for it first for anything guest-side.

- [x] **Multiple HDFs as separate volumes — the 4★ review (2026-08-21).**
  WlkAme's US review is the whole of that rating and its entire body was
  *"Still missing multi-hdd support, to mount several HDF images as diff
  volumes."*

  `ConfigStore` had a hard single-drive assumption: `set("hardfile2", …)`
  **deletes every line with that key**, so a second mount could only ever
  replace the first. Now `append` / `allValues` / `removeWhere` let the
  key repeat, `mountedHardfiles` **parses the config** rather than
  remembering state (so it is right for hand-edited and imported
  configs), each drive gets its own `uae<n>` controller unit, and mounting
  takes the **lowest free** DH number so ejecting DH1 of three refills
  the hole instead of leaving a permanent gap.

  **Verified on the M4 iPad:** two drives mount as DH0/uae0 + DH1/uae1
  with independent hardfile threads; ejecting one leaves the other
  running; after an eject the next mount refills the freed unit rather
  than incrementing. Guest-side, AmigaOS `info` shows the second HDF as
  its own device:

      AmigoTest   98M   Read/Write  AmigoTest     <- second HDF file
      DH0       2047M   Read/Write  Workbench     ] both partitions of
      DH1       5579M   Read/Write  Work          ] the first 8 GB image

  > **Trap that nearly produced a false pass:** the 8 GB system image is
  > an RDB with **two** partitions, `Workbench` and `Work`, so a guest
  > volume list reading `RAM Disk, Work, Workbench` looks like multi-drive
  > success while proving nothing — it is identical with one HDF mounted.
  > The first purpose-built test image was also named `Work`, collided
  > with that partition, and was silently dropped by AmigaOS despite
  > mounting correctly at the emulator level (`Mounting uaehf.device 1`,
  > `Partition 'Work'`). **Give test images a name that cannot collide**
  > — `AmigoTest` is what finally gave an unambiguous result.

  > **Bug found on device, not in review:** `/var` is a symlink to
  > `/private/var`, and the two spellings arrive from different places —
  > config lines (and `healPaths` output) are `/var/…`, while `URL.path`
  > from the file enumerator is `/private/var/…`. The duplicate check
  > compared raw strings, so the *same* image mounted twice. WinUAE's own
  > `directory/hardfile '…' already added` caught it. Both compare and
  > write now go through `canonicalPath()`.

  **Test tooling:** `AmigaDiskCLI` (from `~/Development/AmigaDiskKit`)
  builds what was missing — `disk rdb-build <img> <bytes> --part
  Name:DOS3:::0` then `disk rdb-format <img> <part> <vol>` gives a real
  empty FFS volume, so two drives are visibly different instead of two
  copies of one 8 GB image. Note the size is in **bytes** and partitions
  are addressed by **name**, not index.

- [x] **Fixed the 0.7.1 field crash: stack overflow in the LHA decoder
  (2026-08-21).** All five App Store crash reports on 0.7.1 were one
  signature — `__stack_chk_fail` in `lha_make_table`, reached by
  inserting a `.lha` as a floppy (i.e. any WHDLoad archive). Upstream's
  own validity check was inert because `lha.h` has `#define error
  write_log`, so it logged and fell through into the overflow.

  Three archive-reachable overflows bounded: `count[bitlen[i]]` with a
  17-entry stack array and bit lengths up to 19; `n = getbits(9)` up to
  511 into `c_len[510]`; and run lengths of `getbits(9) + 20` = 531 with
  no bound at all. Plus the Huffman tree walk and a cycle guard.

  **Verified on device 2026-08-21**, not only host-side: inserting
  `diskarc-bad.lha` (a real ADF packed -lh5-, corrupted so it SIGBUSes the
  unpatched decoder) as a floppy made the guard fire **136 times**,
  AmigaOS reported "Not a DOS disk", and the app stayed alive — confirmed
  by amiagent still answering, which requires the emulator running.

  Note the earlier test archives could never have shown this: WinUAE only
  decompresses an archive member it decides to use as a disk image, so an
  `.lha` with no ADF inside (e.g. `Picasso96.lha`) is rejected at the
  header stage and never reaches the Huffman decoder. Build test archives
  with `AmigaDiskCLI lha create <out.lha> <dir>` (packs -lh5-).

  **Also verified against the real decoder**: 150
  fuzzed variants of a real Aminet archive crash upstream **139 times**
  (SIGSEGV/SIGBUS/SIGABRT) and the fixed decoder **zero** times, while
  decoded output for the valid archive is byte-identical
  (`fnv=8392c356fac831b1`, 118 members). Detail in `FINDINGS-2026-08-19.md` §4b.

  **Decided: we fix it ourselves — not filed upstream.**

> **Build numbers have outrun the calendar.** ASC already held `20260823`
> on 2026-08-20, so `scripts/build-release.sh`'s default (`date +%Y%m%d`)
> now produces a number *lower* than the last upload and ASC rejects it.
> Pass an explicit number — `./scripts/build-release.sh 20260824` — until
> the calendar catches up. The script's own comment predicted this.
>
> **Uploading is a manual Organizer step on this Mac.** There is no iOS
> Distribution certificate in the keychain (only *Developer ID
> Application*, which is Mac-outside-the-App-Store), so `xcodebuild
> -exportArchive` fails with `No signing certificate "iOS Distribution"
> found`. Organizer works because it cloud-signs via Xcode's Apple ID
> session, which the CLI cannot see (`error: No Accounts`). The ASC API
> key `4AA2Q26Z9Q` fails differently — `Cloud signing permission error`,
> because it is App Manager and cloud signing needs **Admin**. Flow:
> `build-release.sh <number>` here, then Distribute from Organizer.

- [x] **Keyboard bottom-inset race fixed (2026-08-21).** `Overlay.swift`
  reports the on-screen keyboard's height to the core by scheduling
  `ipaduae_set_bottom_inset(frac)` from a `GeometryReader` via
  `DispatchQueue.main.async`. On hide, `onDisappear` set the inset to 0 —
  and then the *already-queued* block ran and restored the stale value,
  so the picture stayed laid out above a keyboard that was no longer
  there until the next lucky toggle. The queued block now bails unless
  the keyboard is still shown.

  **This was found while chasing a different bug and is not its cause** —
  see below. It only bites with `keyboardOverlayStyle = false`; with the
  default (overlay) style `frac` is pinned to 0 and the inset is never
  set at all.

- [x] **"Too much black on iPhone" — investigated, not a bug
  (2026-08-21).** Reported as over-cropping. Nothing crops: **a 4:3 Amiga
  screen cannot fill a 19.5:9 phone in portrait.** Measured on an iPhone
  17, portrait picture area 1206 x 2333:

  | source | uniform scale | drawn | height used | black |
  |---|---|---|---|---|
  | Amiga 756x576 | x1.595 | 1206x919 | 39% | **61%** |
  | RTG 1280x720 | x0.942 | 1206x678 | 29% | **71%** |

  Landscape is healthy: RTG scales x1.59 to 2035x1145, fills the height,
  ~107 px bars each side. So both modes are bad in portrait — **Fit**
  keeps proportions and leaves 61-71% black, **Stretch** removes the
  black but draws 2.5x too tall. **Decided: leave it centred, accept the
  black.**

  A uniform-scale-and-crop **"Fill" mode was built, measured on device,
  judged far too aggressive, and reverted. Do not re-add it** — in
  portrait it would crop ~60% of the *width*.

  The safe area is dearer than expected and was deliberately left alone:
  **186 px off the top in portrait, 186 px off _each side_ in landscape**
  for the Dynamic Island — 372 of 2622 gone before anything is drawn.
  "Display: Fullscreen" reclaims it.


- [x] **CDs work beyond the CD32 (2026-08-20).** The menu said "CD-ROM
  (CD32)…" and the behaviour matched: `cdimage0` fills a CD slot, but the
  guest only sees it with a CD controller (`cdconmodes`: uae, ide, scsi,
  cdtv, cd32). CD32 and CDTV have one built in; an A1200 or A4000 has
  none, so mounting a CD there did nothing. `mountCD` now sets
  `scsi=true` on non-CD32 machines. Row renamed to "CD-ROM & CD32
  Console…".

  **Boundary:** mounting the CD as a *volume* needs a CD filesystem on
  the Amiga side — `CDFileSystem` plus a `DEVS:DOSDrivers/CD0` mountlist.
  That belongs to the disk image, not to Amigo. **See [[Amiga Imager]]**:
  shipping CD0 in the built images would make CDs work out of the box on
  non-CD32 machines. Not an Amigo bug; do not "fix" it here.



- [x] **Quick controls, bottom-left (2026-08-20).** One tap toggles the
  Amiga keyboard; a long press expands to numpad, function keys and
  virtual joystick. Mirrors the gear: the gear is for setup, this is for
  what you flip mid-session. Showing the keyboard previously took three
  taps through the menu.

  Placement dodges the two things that share that corner — the keyboard's
  bottom strip and the joystick D-pad — by lifting clear of whichever is
  showing, using the keyboard's measured height (already computed for the
  core's bottom-inset report, now also kept in OverlayState). Draws above
  the input overlays; a keyboard covering its own toggle would be absurd.

## Decided against

- [x] **MMU off by default for 040/060 — DECIDED AGAINST 2026-08-23.**
  `docs/PERFORMANCE-2026-08-23.md` measured MMU emulation at **2.23x**
  interpreter throughput (corroborated independently on FS-UAE at 2.08x)
  and recommended defaulting it off. The measurement is accepted; the
  recommendation is not. Real 040/060 have an MMU, SysInfo reports
  `IN USE`, and Enforcer/MuForce and MMU-programming software need it.
  A user who loses speed can see the toggle; a user whose debugger
  silently does nothing cannot see why. **`MachinePanel.swift:49` and the
  `mmu: true` in the `turbo`/`rtgStation` presets all stay.**

  Still to fix: the comment at `MachinePanel.swift:47` claims MMU is
  "both faster and more authentic ... (measured)". The authenticity half
  is right; the speed half is backwards by 2.23x, and the "(measured)"
  is what let it survive — the same failure shape as
  `FINDINGS-2026-08-19.md` §4.1/§4.6. Fix the comment, keep the code.

  Replacement direction: **make the MMU path cheaper** rather than avoid
  it — `docs/PERFORMANCE-2026-08-23.md` §7.


- **Automatic rating prompt.** Built and removed 2026-08-19 at the user's
  call. The numbers argued for it — 445 installs, 5 ratings, a 5.00
  average nobody browsing can see — but Amigo is free, no ads, no IAP and
  GPL, and an r/amiga audience is precisely the crowd that resents being
  nagged. A prompt that costs goodwill to buy ranking is a bad trade for
  this app. Don't re-add it without a decision, not just a metric.

  If the rating count ever needs addressing, the acceptable shape is
  *passive*: a "Rate Amigo" row in About & Licenses that the user taps
  because they want to, never something that appears on its own.

## 0.7.3 — on main, unreleased

- [x] **Clipboard: copy & paste between iOS and the Amiga (2026-08-19).**
  Both directions verified on the iPad Pro M4.

  Most of it already existed: WinUAE's clipboard machinery is complete and
  was already compiled in (Amiga side via the filesys uae-boot handler,
  `od-unix/clipboard.cpp` for IFF FTXT/ILBM, `clipboard_vsync` per frame,
  `WINUAE_UNIX_WITH_IMAGEIO` on). It was gated behind
  `currprefs.clipboard_sharing`, default false.

  **iOS-shaped design.** Reading `UIPasteboard` without user intent raises
  the system "Amigo pasted from <app>" banner, so on iOS the 2-second host
  poll is compiled out, as is the pasteboard read `amiga_clipboard_init`
  did on every Amiga boot. **No C++ reads the pasteboard at all.** iOS →
  Amiga comes in through a SwiftUI `PasteButton` (iOS 16+, we target 17)
  where the tap *is* the consent. Amiga → iOS is automatic, because
  *writing* raises no banner.

  Two paste routes, because `clipboard.device` alone disappoints: the
  Amiga clipboard (Workbench programs that read it), and **type as
  keystrokes**, which works in the Shell, editors and games — all the
  software that never implemented `clipboard.device`, which is most of it.

  ### Three upstream bugs found in `od-unix/clipboard.cpp`

  None of these are ours — they are upstream, in the vendored unix port.
  We are **not proactively filing them** with Toni; the fixes live in
  `patches/0001-ios-port-fixes.patch` and that series is the record.

  **This is not disengagement, and an earlier version of this note said
  so wrongly.** Toni is actively engaged: he replied personally on
  2026-08-18 about the `handle_rga_out` NULL check and mousehack mode 4,
  gave his current address (twilen@winuae.net — the ar.cpp one is
  ancient), and asked a direct question we owe an answer to. The
  distinction is: don't send him every small port-side finding; do finish
  the exchange already under way.

  1. **`clipboard_vsync` gated on `initialized`** — `od-win32` does not.
     The Amiga process blocks on `SIGBREAK_CTRL_D` at `cfloop2` *before*
     it can call mode 15, and mode 15 is the only thing that sets
     `initialized`. The host waited for an init that could only happen
     after a signal it refused to send. Symptom: "clipboard task init" in
     the log, never "clipboard initialized". Amiga → host dead forever.
  2. **The `CBD_CHANGEHOOK` never fires on this port.** Established on
     hardware via the amimcp session reading the guest: clip provably in
     `clipboard.device` unit 0 (read back through ConClip, twice,
     different nonces), `UAE clipboard sharing` alive at pri -10
     throughout, two distinct clip IDs behaving identically (so not
     `cliphook`'s `.same` branch). `filesys.asm` never tests the result of
     the `CBD_CHANGEHOOK` `DoIO`, so a failed install is silent and looks
     exactly like this. **Fix: leave `signaling` set in
     `amiga_clipboard_init`**, so `clipboard_vsync_cb` pokes the task once
     a second and drives `clipread` without the hook.
  3. **`clipboard_put_text` had no dedupe** — latent on desktop because
     nothing there polls. With the poll, `got_data` arrives every second
     and every poll rewrote the host clipboard: on iOS that stomps
     anything the user copies in another app, within a second, forever.
     It would have passed a quick test and ruined the clipboard in daily
     use. Now compares against `last_host_clipboard` first.

  Also fixed on the way: `write_host_clipboard_text` fell back to
  `/usr/bin/pbcopy` via `popen`, which cannot exist on iOS, so the
  direction had nowhere to go even once the handshake worked. Now writes
  `UIPasteboard` directly from `UAEBridge.mm`.

- [ ] **Why does the `CBD_CHANGEHOOK` not install?** The proper fix.
  Polling re-reads the entire clip every second — negligible for text,
  wasteful for a large one. Needs the boot ROM instrumented, which means
  rebuilding `filesys.asm`.

- [x] **The in-app clipboard toggle works — tested, Thomas 2026-09-11.**
  Copy and paste both directions from "Gear → Clipboard → Amiga Clipboard
  Sharing", which is the path a real user takes, and the one that had only
  ever been exercised by pushing `default.uae` with `devicectl`. The
  `CBD_CHANGEHOOK` item below stays open, but it is now tidiness: the
  once-a-second poll is doing the job correctly.

- [x] **Config changes silently reverted after a force-quit.**
  `markBootStable()` ran once per app *launch*, 30s after the overlay
  installed. A machine change restarts the emulator, not the app, so the
  risky-change marker stayed armed for the rest of the session; force-quit
  (swipe up — no chance to run `ipaduae_fast_exit`) and the next launch
  restored `.last-good.uae`. **Affected every machine setting**, not just
  clipboard, and cost most of one investigation.
  `snapshotBeforeRiskyChange` now arms its own 30s timer.

## Quick wins — done 2026-08-18 (warp built, measured, dropped)

- [~] **Warp button — BUILT, REMOVED 2026-08-18, and SUPERSEDED. Do not
  revisit it.** Confirmed by Thomas 2026-09-13: it was dropped in favour of
  a different way to speed up floppy reads, and that replacement shipped.

  **What replaced it: `floppy_speed`** (`ipaduae_set_floppy_speed` in
  `core-ios/ios_glue.cpp`, surfaced as the floppy-speed setting up to
  "Turbo"). It touches only the emulated drive's timing, so sound keeps
  playing and the display keeps drawing while the disk loads faster —
  where warp uncapped the whole machine and made it *feel* slower. It
  applies live through `changed_prefs`, and the core declines turbo for
  non-standard ADFs, so copy-protected originals fall back on their own.
  The reasoning is written out at `ios_glue.cpp:515`.

  Everything below is kept because the *diagnosis* is still worth having —
  it is why the replacement was designed the way it was — but it is
  history, not a plan. The "if it is ever revisited" note at the end no
  longer applies.

  Original entry: wired to the core's own `warpmode()`. On device it
  appeared to make the machine significantly slower, so it was removed
  rather than shipped.

  **Revised 2026-08-19.** `warpmode()` sets `gfx_framerate = 10` whenever
  turbo is on — the display draws **one frame in ten**. At roughly 5 fps
  the picture looks frozen and the machine feels sluggish while emulation
  is in fact running *uncapped* underneath. That fits the observation
  exactly, and it very likely also explains the separate "display stays
  stale after a WHDLoad title exits" report, which came from the same
  afternoon while warp was being tested and has NOT reproduced since warp
  was removed (Turrican 2 AGA, verified 2026-08-19).

  So warp was probably working and only *looked* broken. If it is ever
  revisited, the fix is to stop the frame skip applying — leave
  `gfx_framerate` at 1 and let the uncapped emulation show — rather than
  to abandon the feature. Not proven: nobody confirmed warp was actually
  on during the WHDLoad test.

  The backlog entry said "WinUAE warp mode exists, just expose it". That
  was wrong, and is the reason this got treated as a quick win.

  Leading theory, unconfirmed: with `sound_output=exact` (our default)
  WinUAE paces emulation from the audio buffer. `warpmode()` calls
  `pause_sound()`, and `finish_sound_buffer()` discards the buffer under
  turbo — so warp removes the clock the emulation was pacing against and
  pacing falls back to `compute_vsynctime()`. `gfx_framerate=10` (frame
  skip) may also not be honoured by the unix present path. Nothing in
  `od-unix/` reads `turbo_emulation` except that one line in `sound.cpp`.

  To retry properly: instrument emulated FPS on device, toggle warp, and
  find what actually paces the loop with vsync off and sound discarded.
  Real value is **floppy-based games**, where load time is wall-clock
  bound no matter how fast the CPU is — an HDF-booting 68060 does not
  need it, which is why this went unnoticed until someone timed it.
- [x] **Drag & drop from Files** — drop onto the picture; a single floppy
  goes straight into DF0. The interaction sits on SDL's view, since
  `PassthroughWindow` rejects touches outside its own controls.
- [x] **Floppy haptics** — polls `gui_ledstate` at 30 Hz rather than
  adding a cross-thread callback out of `gui_led()`. iPhone only; iPads
  have no Taptic Engine, so the row is hidden there.
- [x] **DF2/DF3** — drive count in the Machine panel, applied through
  `changed_prefs` with no restart; extra rows appear only when the
  machine has the drives.
- [x] **CRT shader** — landed as scanlines rather than a shader: the SDL
  renderer already composites a scanline overlay from `currprefs.gf[]`
  every frame, so four strength steps over those prefs get the look with
  no shader pipeline and no restart.
- [x] **Keyboard layout polish** — rows totalled 13 to 15.3 key-units, so
  the shared unit was set by the widest row and short rows ended ragged.
  Every row now totals 15.0, and the unit is solved per row so differing
  gap counts still end flush.
- [x] **In-app import** — `UIDocumentPickerViewController` from the
  overlay window. Needed a `modalActive` escape hatch in
  `PassthroughWindow.hitTest`, or the picker would have been visible and
  completely untouchable.

## Boot hang — FIXED 2026-08-20

`hardfile.cpp` `start_thread()` ignored `uae_start_thread`'s failure
return and then spun forever on the emulation thread waiting for a thread
that was never created. Return is checked now, the wait is bounded, and
`pthread_create`'s errno is logged. Detail in
`docs/FINDINGS-2026-08-19.md` §2.

Still open: **why** `pthread_create` fails. Thread exhaustion across
repeated resets is the suspect. The next occurrence logs the errno.

## (superseded) Boot hang — diagnosed, parked

**Paused deliberately.** Severity is low: only ever reached by a
deliberate stress sequence, no user reports, nothing from testers,
nothing on the live release. It does not bother anyone.

Diagnosed as a **host-side deadlock** between the emulation thread and
the hardfile thread, reached through an rtarea trap — not a chipset
problem. Full evidence, the ruled-out hypotheses and the reproduction
recipe are in **`docs/FINDINGS-2026-08-19.md` §2**.

Everything needed to resume is in place: file logging, the hang watchdog,
and `test/autostress` which reproduces it in about five minutes without a
human. Pick it up if it ever affects a real user.

## (superseded) Boot hang after screen switch + reset (2026-08-19)

Distinct from the RGA NULL crash, and **the RGA guard did not fire**, so
Toni's dummy-pointer variant held at those two sites. This is something
else.

Reproduced by the user: several screen switches, then a reset. The app
stays **alive** (process present) but the emulation stops dead and the
display freezes. Full log saved at
`~/Desktop/amigo/amigo-hang-20260819.log` (684 lines).

The log ends exactly here:

    Unix RTG host mode list: 12 modes
    Unix uaegfx.card 3.4 init @4000E1AC (2688 bytes modes)
    Unix RTG P96 RESINFO: 4000E250-4000ECD0 (2688 bytes)
    PAL mode V=49.7614Hz ... RTG=0/0
    PAL mode V=49.9204Hz ... RTG=0/0
    hardfile thread starting, unit 0
    <nothing further>

A healthy boot continues past that point with:

    hardfile thread starting, unit 0
    Tablet driver running (...)
    clipboard task init: ...
    Creating UAE bsdsocket.library 4.1

So the guest never reaches its own startup. It hangs after both RDB
partitions mount and uaegfx initialises, right as the host-side hardfile
thread starts — which makes a deadlock between that thread and the
emulation thread the obvious first suspect, though nothing has been
proven.

**Controlled 2026-08-19: the hang is NOT caused by Toni's dummy pointers.**
Three builds, same stress sequence (screen switches, then reset), all with
file logging:

| build | result |
|---|---|
| dummies + NULL guard | hang at `hardfile thread starting, unit 0` |
| dummies, guard REMOVED | same hang, **no crash**, process alive |
| `NULL` restored + guard (control) | same hang, identical signature |

The middle row is the useful one for upstream: with the guard removed a
genuine NULL dereference would have segfaulted, and it did not. So the
dummy pointers hold. The bottom row rules out the obvious confound — the
hang reproduces without them.

Also: the RGA guard did not fire once in any run today, so the original
crash was never reproduced and we still owe Toni no `reg`/`type` bits.

- [x] **Blocked or spinning — ANSWERED 2026-08-20: fully blocked.**
  A watchdog on its own thread (the main thread wedges with the emulation,
  so nothing scheduled there can report) dumps state when the beam stops:

      hangdiag[stall]:    pc=00f04004 stopped=0 intena=602c intreq=1040
                          bplcon0=0200 ERSY=0 genlock=0 beamcon0=0020 vpos=19 hpos=1
      hangdiag[stall+1s]: (byte-identical)

  `pc`, `vpos` and `hpos` are unchanged across a full second, so **the
  emulation thread is not executing at all** — not a guest-side poll,
  which would still advance the beam.

  This rules out three of Toni's four candidates: not STOP-with-interrupts
  -masked (`stopped=0`, and `intena` matches a healthy machine — note a
  healthy idle boot reads `stopped=1`, so that one would have misled us
  without the baseline), not ERSY (`ERSY=0`), not a CPU poll. BEAMCON0 had
  been written (`0020` vs `0000` healthy) but is not implicated.

  **PC is in the rtarea and the host thread is stopped, always right after
  `hardfile thread starting, unit 0`.** That reads as a host-side deadlock
  between the emulation thread and the hardfile thread, reached through a
  trap — not a chipset-timing bug, and so probably not upstream's.

- [x] **Reproduces automatically now** (`test/autostress`, DO NOT MERGE):
  injects left-Amiga+M screen switches and a reset on a timer, so the
  sequence runs without a human. Caught the hang within ~5 minutes.
  *Gotcha:* Swift `NSLog` does NOT reach the file log — only the core's
  `write_log` does — so the stress driver's own lines are invisible there.
  The second boot sequence in the log is the proof it ran.
- [x] Try it with the HDF unmounted — **answered by `afaa319` (2026-08-20)**:
  the hardfile thread is definitively involved. `start_thread()` ignored
  `uae_start_thread`'s failure return and spun forever.
- [x] Try with RTG off — **not needed.** `afaa319` root-caused the hang, and
  RTG was a coincidence of the reproduction recipe, not a cause.
  **Still genuinely open above: WHY `pthread_create` fails.**

Only found because the log is now written to a file. Three earlier
attempts at this produced nothing because `devicectl --console` had gone
silent while appearing connected.

## Upstream: the RGA thread with Toni Wilen — ANSWERED 2026-08-21

**Closed from our side.** Toni replied 2026-08-18 on two patches; Thomas
answered the same day and committed to shipping a build that logs the RGA
reg/type when the NULL slot fires and sending him the type bits. **Those
bits do not exist, and he has now been told so** — reply sent 2026-08-21
to `twilen@winuae.net`.

- [x] **Capture the RGA NULL-slot type bits and send them — CANNOT, and
  said so.** The logging shipped: `custom.cpp` `handle_rga_out()`, guarded
  by a `null_ref_logged` static so it fires once per session:

      RGA refresh/strobe slot with NULL pointer skipped (reg=%04x type=%08x)

  **It never fired.** Two days, many 68040+RTG boots, RTG screen switches
  (left-Amiga+M, opening and closing RTG screens), a native-AGA round trip
  in and out of Turrican 2 — with Toni's dummy pointers in place, with them
  reverted, and finally with the check removed entirely so a NULL would
  segfault outright rather than be skipped. So the crash predates the check
  and is rarer than we implied when we promised the data.

  The reply also thanked him for reversing the dummy pointers, and said
  why that mattered more here than upstream: our test machine is a 68040
  with `cycle_exact=false`, the one configuration where the bitplane DMA
  pointer conflict could never show, and the build was on its way to
  TestFlight.

  **The two standing offers were deliberately NOT renewed** — testing
  `clear_rga()`/`check_rga_out()` variants, and redoing the mousehack
  patch as an opt-in prefs flag. Both were offered on 08-18 and may still
  be live in his head; we chose to let them lapse rather than re-commit,
  on the grounds that Amigo is spare-time and there is no capacity for a
  back-and-forth. **Do not re-offer either without deciding the time is
  actually there.** If he takes one up, that is a decision to make then,
  not a promise already made.

  The unsent-hypothesis material — `bitplane_rga_ptmod()` sitting under
  `if (!custom_disabled)` in `do_cck()` while `handle_rga_out()` does not,
  `custom_disabled` following `ad->picasso_on`, and the exact-equality
  `r->type ==` tests — went in the long draft but was cut from what was
  sent. It stays in `docs/FINDINGS-2026-08-19.md` §1.4 in case the log
  ever does fire and the thread reopens.

  Our own guard stays local: the difference between a skipped refresh and
  a crashed app on someone's iPad. We are not asking upstream to carry it.

## From English Amiga Board (2026-08-19)

> Original post, kept verbatim because paraphrasing has already cost us
> once: *"Haven't found any particular bugs except 1:1 touch doesn't seem
> to work on iPhone (but I need more testing to be sure) and the fact that
> it's not saving to .last-good unless I overwrite the config myself. The
> LEDs also look weird in portrait mode - they look better in landscape
> mode but they seem stretched and blurry. IIRC the same happened on my
> iPad. Any plans of introducing an automatic Warp mode similar to
> vAmigaWeb? That's very handy on a smartphone."*

- [x] **"Not saving to .last-good unless I overwrite the config myself" —
  ALREADY FIXED, shipped in 0.7.2 (in review 2026-08-19).** This is the
  config-revert bug seen from outside. `markBootStable()` ran once per app
  *launch*, 30s after the overlay installed; a machine change restarts the
  emulator, not the app, so any change made later in a session stayed
  armed and a force-quit made the next launch restore `.last-good.uae`.
  From the user's seat: settings silently do not stick, and overwriting
  the config by hand is the only thing that survives.
  `snapshotBeforeRiskyChange` now arms its own 30s timer.

  **Tell him it is fixed and in the release currently in review** — he
  reported a real bug precisely and deserves to know it landed before he
  wrote in.



- [x] **LED bar blur — FIXED 2026-08-19, needs a look on device.** The bar
  was drawn once at 1x (`TD_TOTAL_HEIGHT` = 11 px tall) and magnified to
  `statusbar_display_height() * pixel_scale_y` with linear filtering — 4x
  on a 2x screen, 6x on a 3x phone. It is now supersampled: a per-frame
  `s_status_scale` (1..4) sizes the source buffer to
  `frame->width * scale` by `TD_TOTAL_HEIGHT * scale`, chosen in
  `make_video_layout()` from the height the bar is actually presented at.
  Magnification drops from 4-6x to about 1.0-1.5x vertically and to a
  *downscale* horizontally.

  Two things worth knowing about the implementation:
  - `statusline_set_multiplier()` **ignores its width/height arguments**
    and reads `currprefs.leds_on_screen_multiplier` instead. That pref is
    persisted as `show_leds_size`, so it is saved and restored around the
    call — a device-derived value must never reach a config file. Same
    read-path-must-not-write rule as the DF1 and RTG regressions.
  - Sizing the buffer to the *presented* width (the obvious first move,
    and what this was written as before the arithmetic was checked)
    **overflows**: `draw_status_line_single()` places the row at
    `totalwidth - (padx + VISIBLE_LEDS * td_width) * scale`, and with
    `VISIBLE_LEDS` = 13 at `td_width` = 30 that is -397 in portrait at
    scale 4. Scaling both axes by the same factor keeps `x_start`
    positive by construction.

- [ ] **LED bar stretch — NOT fixed, and it is a design decision, not a
  bug.** Supersampling scales both axes equally, so the on-screen *shape*
  is unchanged: the LEDs are as non-square as they were, just sharp now.
  The anisotropy is structural — vertical magnification comes from
  `pixel_scale_y`, horizontal from `safe_w / frame->width`, so they only
  agree by accident. Measured ratio: ~1.7:1 landscape, ~3.7:1 portrait.

  Square LEDs in portrait need `status_height = 11 * safe_w / 720`, i.e.
  about 18 px where the bar is currently 66 — a bar 3.7x shorter. Going
  the other way and widening the row does not fit either: 13 LEDs need
  `394 * scale` px and portrait only has room for about half that. So on
  a narrow screen there is genuinely no room for 13 square LEDs at this
  bar height, which is presumably why upstream stretches. Real options,
  all of them product calls: a shorter bar in portrait, fewer LEDs
  (hide disabled drives), or leave it.

- [x] **"1:1 Mouse: On" no longer lies on Kickstart 1.3** — fixed in
  `7fd5c9c` and shipped in 0.7.5. The row reads "On — not active" when
  `mousehackLive` is false (`Overlay.swift:1199`), `ipaduae_mousehack_alive()`
  backs it, and BootCheck names it as a finding. The original report:
  mousehack needs KS 2.0+;
  below that `video_sdl.cpp` falls back to relative drag-hold, silently,
  while the menu row still claims 1:1. `mh_alive` is already known to the
  core. Reported from EAB as "1:1 touch doesn't seem to work on iPhone" —
  note that iPhone has neither trackpad nor Pencil, so finger-only 1:1 is
  a poor fit there regardless.

- [x] **Warp / automatic warp — DECLINED 2026-08-19.** EAB asked for
  vAmigaWeb-style automatic warp. Warp was built, measured and removed,
  and the decision is not to revisit it.

  Note for whoever answers EAB: the "it appeared slower" reading was
  almost certainly wrong — `warpmode()` sets `gfx_framerate = 10`, so the
  display draws one frame in ten while emulation runs uncapped. That is
  a fixable presentation problem, not a broken feature. So this is a
  product decision, not a technical dead end, and it declines a request
  someone made explicitly. Worth saying plainly to them rather than
  implying it does not work.

  Also worth knowing when replying: warp's real value *is* the ADF case
  they are asking about — floppy loading is wall-clock bound no matter
  how fast the CPU is, which is exactly why an HDF-booting setup sees no
  benefit from it.

## From the r/amiga launch thread (2026-08-15, prioritized)

- [x] **Portrait "keyboard below screen" layout** — done: keyboard strip
  reported as bottom inset, picture lays out above it; Picture Fit/Stretch
  menu toggle (default Stretch).
- [x] **Cursor keys type again** (r/amiga 08-16) — kbd2 occupies the
  joystick port only while the Virtual Joystick overlay is shown.
- [x] **CD support, stage 1: mounting UI + CD32 preset** — done: CDs
  folder, CD-ROM picker (cue/ccd/mds/nrg/iso), cdimage0 plumbing, CD32
  via `quickstart=cd32,0` (built-in machine + auto ROM resolution).
- [x] **CD support, stage 2: CHD** — done: vendored static libFLAC 1.5.0
  (scripts/build-flac-ios.sh), CMake escape hatch, CHD flags on, .chd in
  the CD picker.
- [x] **Both shift keys read as left shift** (DotMatrixHead) — "makes
  playing pinball impossible". **FIXED and hardware-verified 2026-08-18**,
  merged; see the 0.7.2 section above. This was the last open item from
  the thread — every reported issue now has an answer.
- [x] **Pro Controller not working in Project X** — CLOSED 2026-08-19 as
  stale; the report predates Bluetooth controller support (0.7.0), see
  the Project X entry above. Attributed to DotMatrixHead here but it was
  u/Working_Ladder_51 who reported it.


- [x] **Vision Pro "Designed for iPad"** — **already enabled**, confirmed in
  App Store Connect 2026-08-22, and verified on the visionOS 26.5 simulator
  the same day; both facts are recorded further down this very file. Still
  unverified: real eye and pinch input on a headset. Original note: ASC
  availability checkbox, no
  build change. Verify on visionOS sim first: overlay UIWindow composites,
  right-click reachable (recommend Bluetooth mouse in help). Native
  target: 1-2 weeks, only if compat mode shows demand.

Done: controller-routing-lost-on-restart fix, LHA/LZX/7z pickers,
Controls & Help panel, tap-then-drag + hold-to-drag + KS1.3 1:1
fallback (all 0.7.1 candidates). iPhone: shipped with 0.7.0.

## From App Store reviews (2026-08-15 → 08-27)

Six written reviews, 22 ratings across nine territories, 4.55 average.
**All six answered as of 2026-09-08.**

- [x] **The 2★ "Almost works" (Dethmuerte, US, 09-03) — answered 2026-09-08.**
  Bootable ADF read and handed back, A2000 3.1 ROM imported. The reply
  names the two two-tap causes (ROM imported but not selected; A1200
  default machine vs an A500-era game → A500 preset), points at 0.7.7's
  setup check and the Quick Start, and asks for the game name on GitHub.
- [x] **The 4★ "So close!" (Chad, US, 08-24) — answered 2026-09-08.** 0.7.6
  fixed every line of it; the reply says which bug caused the stuck click
  and the unwanted drags, gives both pressure routes and the TVPaint
  tablet-type step, and keeps the stroke-width caveat.

*(Earlier text follows.)* Five written reviews, 18 ratings across
DE/GB/HR/PT/SE/US, 4.61 average. Three carry feature requests; one is the
only rating in its storefront.

- [x] **The 2★ (Beronk, PT, 08-27) — answered in ASC 2026-08-28.** Whole
  body: *"All games i tried that work on other emulators don't work on
  this one."* No configuration is visible in the ASC payload — reviews
  carry no device or ROM detail — so the reply names the most likely
  cause rather than claiming to know it: the **bundled AROS ROM**. AROS
  boots, but most floppy games drive the hardware directly and will not
  run on it, and an emulator that "works" elsewhere is almost always one
  where a real Kickstart was already set up. The reply gives the fix
  (own ROM into `Kickstarts`, gear menu → Kickstart ROM, reset) and asks
  for game names at the issue tracker if it was already tried.

  > Worth revisiting the store text: `docs/APPSTORE.md:80` promises the
  > bundled ROM "boots many titles without any Amiga files", which is
  > optimistic for exactly the floppy games this reviewer tried. One
  > 2★ is the entire PT storefront average.

- [x] **PS4/PS5 joypad** (Smurfy2000, 5★ GB, 08-15) — "would really
  appreciate PS5 joypad support". Done. The later 08-19 review reports a
  PS4 pad working with no setup at all, so the original report was most
  likely a pairing problem rather than missing support.
- [x] **Multiple HDFs mounted as separate volumes — SHIPPED in 0.7.5,
  live 2026-08-25** (WlkAme, 4★ US, 08-19) — "still missing multi-hdd
  support, to mount several HDF images as diff volumes". The whole review,
  and part of why the US average sits at 4.00.

  The 2026-08-22 response said only *"this will be introduced in 0.7.5"*.
  **Replaced 2026-08-28** with one saying it is live, which re-notifies
  the reviewer — the cheapest way to turn this one into a reason to look
  again.

  > **There is no PATCH for a review response.** `POST
  > /v1/customerReviewResponses` against a review that already has one
  > *replaces* it and mints a new response id; the old one is gone. Both
  > responses go to `PENDING_PUBLISH` and are moderated by Apple before
  > they appear, so an edit is not visible immediately.
- [~] **Virtual joystick polish + auto-fire** (Smurfy2000, 5★ GB, 08-15)
  — "some enhancement to the virtual joystick would perhaps improve use
  ability (UI enhancements and auto fire support)". **Auto-fire shipped in
  0.7.5** (`9da5d82`): the Controller submenu's "Auto-Fire: N/sec" row
  (6/10/15) drives both the pad and `VirtualJoystickView`, which runs its
  own `autoFireTimer` off the same `autoFireRate`. This entry stayed open
  by mistake until 2026-09-08. Only the UI-polish half is still open.

Not a request, but worth keeping: NeilDeWheel's 5★ (GB, 08-19) is a
working recipe someone found without help — rename the AGS 3 AGA `.img`
to `.hdf` into `amigo/HardDrive`, Kickstart 3.1 into `amigo/Kickstart`,
select both, boot. "It took me longer to copy the files than it did to
get AGS running." That path is worth protecting in any Hard Drive UI
change, and it reads like the quick-start the help panel wants.

## From user mail (2026-08-25)

- [x] **AHI via `uae.audio` — the UAESND board was never put on the bus.
  FIXED and hardware-verified 2026-08-25.**

  Oli Förster, by mail: HippoPlayer reports an AHI device error and the
  AHI Prefs test tone is silent. His AHI is configured with `uae.audio`,
  and **the same HDD image works under Amiberry on the Mac** — so the
  guest side was correct and this was ours.

  `uae.audio` is the AHI driver for WinUAE's UAESND autoconfig sound
  card, registered in `vendor/WinUAE/expansion.cpp:6329` as `uaesnd_z2` /
  `uaesnd_z3` under `WITH_TOCCATA`, which `CMakeLists.txt:885` defines.
  The board's implementation is compiled in — `sndboard.cpp` and
  `od-unix/sndboard_host.cpp` are both in the core source list, and
  `nm build/ios/libuaecore.a` finds `uaesndboard_init_z2`. What was
  missing was the configuration: `default.uae` carried exactly one sound
  line, `sound_output=exact`. No board on the bus, so the driver found no
  device to open.

  UAESND is `ROMTYPE_NOT`, so it takes no ROM file and presence is
  signalled by the literal string `:ENABLED` in the romfile field — the
  same `:`-marker convention as `kickstart_rom_file=:AROS`. The line is
  therefore `uaesnd_z2_rom_file=:ENABLED`.

  Fixed in `app/Resources/default.uae` (fresh installs) and
  `ConfigStore.ensureSoundBoard(in:)`, which adds the line to any config
  lacking it from `healAllConfigurations()` at startup and from
  `loadConfiguration(name:)`. Saved configs matter more than the shipped
  default: someone who already has a machine set up is exactly the person
  with an AmigaOS install carrying AHI. A config that *names* the key with
  an empty value is left alone, so turning the board back off is possible.

  **Verified on the M4 iPad**, guest AmigaOS 3.2.3 (Kickstart 47.115),
  68030, with `tools/amiga/uaesndprobe.c` — which does the same
  `FindConfigDev(NULL, 6502, 2)` `uae.audio` does (`uaesnd_ahi.s:1242`)
  and then reads the board's identification registers at base + `$80`:

  | build | probe |
  |---|---|
  | before the fix | `ABSENT: no board with manufacturer 6502 product 2` (rc 5) |
  | after the fix | `PRESENT: UAESND at 0x00E90000, 65536 bytes` (rc 0) |

  and the board answers: `uae_version=0x00060100`, `snd version 1.0`,
  `frequency 44100`, `max channels 8`, `max streams 8`. The host log
  agrees — `Card 3: Z2 0x00e90000 64K IO uaesnd z2`.

  The fix reached that machine through `ensureSoundBoard()`, not through
  the shipped default: the config on it was a hand-made one with no
  `uaesnd` line, and the startup heal appended it.

  - [x] **Does the extra board shift autoconfig order?** No. The worry was
    Zorro II space, since the config carries `fastmem_size=8` and 8 MB of
    Z2 Fast RAM fills `0x00200000`–`0x009FFFFF`, which is the whole Z2
    *RAM* window. It does not matter: UAESND is a 64K **I/O** board and
    lands at `0x00E90000`, in the Z2 I/O window, alongside the Filesystem
    autoconfig ROM at `0x00EA0000`. Z3 Fast RAM still gets `0x40000000`
    and RTG still gets `0x48000000`; `uaegfx.card 3.4 init` with 12 modes
    and `RTG=1/1` after the change. No autoconfig complaint in the log.

  Still open:

  - [ ] **AHI playing sound is not proven — only that the driver can now
    find its board.** Proving the last step needs `uae.audio` inside the
    guest, and the guest's AHI 4.18 install has only `paula.audio` and
    `filesave.audio` in `DEVS:AHI`. Oli has the driver from his Amiberry
    setup; ours does not. What *is* proven is exactly the thing that was
    broken — `FindConfigDev` now succeeds where it returned NULL before.

  - [ ] **Ship `uae.audio`, and ship it as an amipkg package rather than
    in the app bundle.** `scripts/build-uae-audio.sh` now builds it from
    `vendor/WinUAE/uaesnd_ahi.s`, so the binary is no longer a blocker.
    Two findings that shape the decision:

    - **It cannot be built against any released AHI SDK.** Aminet's
      `dev/misc/ahidev_4.18.lha` is the newest developer archive there is,
      and its Asm side is still `ahi_sub.i` 4.1 from 1997 — it predates
      both `AHIST_L7_1` (`$00c3000a`) and `AHISF_KNOWMULTICHANNEL` (bit 7)
      that this driver uses. The recipe has to take those two includes
      from AHI's `BRANCH_6` on GitHub. Worth knowing before anyone
      promises a rebuild.

    - **The driver alone is not enough.** AHI only offers a driver that a
      `DEVS:AudioModes` entry names, and WinUAE's repository ships only
      the `.s` — no mode file. Oli's working setup must have got both from
      Amiberry. So the shippable unit is `uae.audio` **plus** an
      AudioModes entry, which is a package, not a file — and `amiga-pkg`
      already carries an `ahi` package this could depend on. That keeps a
      GPL 68k binary out of the App Store bundle, which is the right place
      for it not to be.

## Apple TV / tvOS — requested by mail (assessed 2026-09-05)

Not decided. **The emulator would port; the app would not.**

Unlike the Vision Pro question above, this is not a compatibility-mode
freebie: tvOS is a separate platform (device family 3, we ship `1,2`), and the
parts of Amigo that are *not* the emulator have no tvOS equivalent.

**What ports for free.** WinUAE on the Unix/SDL3 layer — SDL3 supports tvOS —
so emulation, RTG and the UAESND audio path are platform-neutral. Controller
support is already the right shape for a television: CD32 pad on port 1,
auto-fire, MFi pairing. Games with a pad would work on day one.

**What blocks it.** In order of certainty:

| | |
|---|---|
| **No Files app, no document picker** | CERTAIN. Drag & drop from Files, `on my iPad/amigo/HardDrive` and the iCloud setup sync all have no tvOS equivalent. Getting a Kickstart ROM and an ADF onto the device needs an in-app LAN server, a CloudKit path, or URL downloads — none of which exist. **This is the work: a new ingest, not a port.** |
| **Storage is a purgeable cache** | LIKELY. tvOS expects anything essential to be re-downloadable or in iCloud; an 8 GB HDF does not fit that model. Re-check the current limits before planning. |
| **No pointing device** | **RESOLVED 2026-09-08 — a mouse is supported.** `GCMouse` is available on tvOS 14.0+ (Apple's GameController docs list tvOS in the platforms array), and SDL3's `src/video/uikit/SDL_uikitevents.m` initialises it under `@available(iOS 14.1, tvOS 14.1, *)` with no tvOS exclusion, so a Bluetooth mouse would reach SDL on Apple TV. There is still no touch, no Pencil and no trackpad, but Workbench is drivable: the product could be "an Amiga on a TV", not only games. *(Was: UNVERIFIED and load-bearing.)* |

**The argument for doing nothing.** Smurfy2000's 5★ (2026-08-15): *"So cool to
experience Amiga on my iPad and connect to my TV screen."* AirPlay and USB-C
output already serve the television case for iPad owners, and both are on the
store page. The request may therefore be "I own an Apple TV and not an iPad" —
a market question, not a capability gap.

- [ ] **Ask the sender what they would run: games with a controller, or
  Workbench and applications.** That answer decides whether the ingest work is
  worth starting. Draft reply is in the vault note.
- [x] **Verify whether tvOS supports a mouse** (and whether SDL3 surfaces it).
  Yes on both counts — see the table above (2026-09-08).
- [x] **SDL3 for tvOS — BUILT on `feature/tvos` (2026-09-08).** That branch's
  `build-sdl3.sh` produces four slices and its vendored xcframework carries
  them. **`main`'s copy still has two**, so the sentence below is true of
  this checkout and false of the project — which is exactly how a reader
  concludes the spike has not started. Merge is blocked on a device test of
  the rebuilt iOS slices, not on the tvOS work. Original:
  `vendor/SDL3/SDL3.xcframework`
  carries `ios-arm64` and the iOS simulator slice only; `scripts/build-sdl3.sh`
  builds for `iphoneos`. A tvOS spike starts with an `appletvos` SDL3 build.
- [x] An external improvement plan was reviewed against this tree on
  2026-09-08: `docs/IMPROVEMENT-PLAN-REVIEW-2026-09-08.md`. Its tvOS section
  agrees with this assessment.
- [ ] Confirm current tvOS local-storage limits and whether an app may keep a
  multi-GB file across launches.

Vault: `Tracking/2026-09-05 Amigo mail — tvOS version request.md`

## Apple Vision Pro — "Designed for iPad" only (assessed 2026-08-22)

Decided: **compatibility mode, not a native visionOS port.**

> **TESTED AND WORKING — visionOS 26.5 simulator, 2026-08-22.** The app
> launches, the emulator runs and animates (AROS boots to "Waiting for
> bootable media", LED counters ticking), and **the whole SwiftUI overlay
> renders correctly over the SDL window** — gear, QuickDisplay, quick
> controls, disk button, first-run hint and LED bar all present and
> correctly placed. That was the main risk: the overlay lives in a
> separate `PassthroughWindow` at `.alert` level, exactly the arrangement
> compatibility mode can get wrong. It does not.
>
> Presented geometry is an iPad Pro 11" window with essentially no safe-area
> loss: `out=2388x1668 safe=0,0 2388x1628 status=44 frame_area=1584`.
> No errors in the log.
>
> Reproduce: `xcodebuild -downloadPlatform visionOS` (7.31 GB), then
> `xcrun simctl create "Vision Pro Test" …SimDeviceType.Apple-Vision-Pro-4K
> …SimRuntime.xrOS-26-5` — note the **4K** device type; the plain
> `Apple-Vision-Pro` type reports "Incompatible device". Build with
> `-destination 'platform=visionOS Simulator,name=Vision Pro Test'`; it
> produces a `Debug-iphonesimulator` binary, which is correct — compatibility
> mode runs the iOS build.
>
> **Still unverified: input.** The simulator drives look-and-pinch from a
> mouse, which is not eye tracking, and no Vision Pro hardware is paired.

**The app is already eligible, with zero code changes.** The four things
that normally disqualify an iPad app all check out:

| check | result |
|---|---|
| `UIRequiredDeviceCapabilities` | none declared |
| `UIRequiresFullScreen` | `false` |
| CoreHaptics | guarded by `capabilitiesForHardware().supportsHaptics`, no-ops cleanly |
| Device family / orientations | `1,2`, all four |

**Already enabled** (confirmed in App Store Connect 2026-08-22) — Apple
makes compatible iPad apps available on Vision Pro by default, opt-*out*
rather than opt-in. So Vision Pro support has effectively been shipping
since launch; what was missing was any evidence it worked, which the
simulator test now supplies.

**No installs yet:** the sales data buckets are iPad 467 / iPhone 176 /
Desktop 45 (688 total through 2026-08-21) with no Vision entry — and Mac
appears separately as "Desktop", so Vision Pro would too if anyone had
installed it.

> **Do not use `supportedDevices` from the iTunes lookup to check platform
> availability.** It reports **0 Mac** devices for an app that is
> demonstrably on Mac with 45 installs, so it does not enumerate
> compatibility platforms at all. The App Store Connect UI is the only
> reliable source; `appAvailabilityV2` in the API covers territories only.

> **Test before announcing.** visionOS synthesises touch from
> look-and-pinch, and Amigo deliberately bypasses SDL's touch-to-mouse
> synthesis (`SDL_TOUCH_MOUSE_EVENTS=0`) for a custom trackpad-style
> finger path in `video_sdl.cpp`. That is the most likely thing to feel
> wrong. The virtual joystick and Pencil paths do not translate either.
> Hardware keyboard + game controller on a large virtual screen use
> native paths and should be the recommended way to play.

**A native visionOS target is explicitly not planned.** SDL3 supports
visionOS, but `vendor/SDL3/SDL3.xcframework` currently ships only
`ios-arm64` and `ios-arm64_x86_64-simulator` slices, so it would need
rebuilding — and the whole input model (eye + pinch, no hover pointer,
no Pencil) would have to be reworked.

## Killer features (medium)

- [x] **Save-state UI** — shipped: 3 slots + 5-min autosave (quick-state
  machinery, StatePanel). Later polish: screen thumbnails per slot, pin
  the config per slot (states are fragile across config changes).
- [ ] **Phosphor / Metal post-process.** The *scanline* look already shipped
  in 0.7.5 (`Overlay.swift:1097` — CRT Scanlines Off/Light/Medium/Heavy), so
  what is left is the further step, and nobody has asked for it since.
  Original entry: scanlines/phosphor Metal post-process on the SDL
  texture; the most-requested emulator feature.
- [ ] **Disk-set swap strip** — detect "Disk 1 of 3" filename sets, show a
  one-tap swap bar when a game asks for the next disk.
- [ ] **In-app disk creation via AmigaDiskKit** — "New blank ADF / new
  RDB-formatted HDF…" in the Hard Drive menu.
- [ ] AmigaDiskKit-powered media browser (peek inside HDFs/ADFs).

## Ambitious (demo-day)

- [x] **External display** — shipped with `feature/showcase`:
  `ipaduae_set_external_display`, TV Out row in Overlay.swift. USB-C and
  AirPlay, controls stay on the iPad.
- [x] **Apple Pencil hover as pointer** — shipped:
  `PencilSupport.swift` / `PencilHoverDriver`. Needs an M2+ iPad.
- [x] **iCloud-synced setups** — shipped in 0.7.2; see *iCloud — in 0.7.2
  after all* above for scope and what is still unverified (the second
  device). The GUI-Run blocker this entry used to describe never applied.
  *(Superseded text, kept for the record: IMPLEMENTED on
  feature/icloud-sync; blocked on one-time Xcode GUI Run to register the
  container. Corrected 2026-09-08.)*
- [ ] **App Intents/Shortcuts** — "Boot <config>" from Spotlight/widgets.

## Power / energy

- [x] **Power modes — speed steps Original / 2× / Maximum, built 2026-12-11
  on `duo-followups` for 0.8.1** (Thomas chose the steps after the WinUAE
  finding below). `ConfigStore.Machine.speed` replaces `maxSpeed`:
  Original = `cpu_speed=real`, 2× = `real` + `cpu_throttle=1000.0`,
  Maximum = `cpu_speed=max`. Old configs need no migration: they carry only
  `cpu_speed`, read as max → Maximum, real → Original. Display Sync sits
  next to the speed picker in Machine and applies live. **Low Power Mode**
  (`LowPowerSpeed.swift`) holds a faster step at Original through
  `ipaduae_set_cpu_speed_step` (changed_prefs, no restart) and goes back
  when it ends; it re-asserts every 2 s while holding, because a config
  restart reloads the configured step. The main menu says
  "Speed: Original (Low Power Mode)". Never written to the config:
  checked by md5 in the simulator, with a DEBUG-only stand-in for Low Power
  Mode (`notifyutil -p de.amiga-imager.uae.toggleLowPower`); the real iOS
  switch and the re-assert after a restart are untested.

  > **Measured 2026-12-11, simulator on an M1 Max Mac** (iPad 27 QA
  > simulator, Kickstart 3.2, CPU keys exactly as `writeMachine` writes
  > them, `cpu_idle=0`). Guest: amibench 2.0 `int` phase, reps per emulated
  > second, three runs each; it boots its own disk, so "busy" is amibench
  > running and "idle" the CLI prompt after it. Workbench idle is the QA
  > system image on the 68040 without MMU. Host CPU = `top` on the Amigo
  > process, % of one core, 2 s samples over ~20 s.
  >
  > | Step | 68040 int/s | 68040+MMU int/s | 68020 int/s | Host CPU busy (040 / 040+MMU / 020) | Host CPU idle CLI (040) | Host CPU Workbench idle (040) |
  > |---|---|---|---|---|---|---|
  > | Original | 370,370 | 740,741 | 184,000 | 34 / 105* / 31 % | 30 % | 33 % |
  > | 2× | 740,741 | 1,488,372 | 370,370 | 53 / 87 / 37 % | 33 % | 34 % |
  > | Maximum | ~7.5 M | ~4.15 M | ~3.27 M | 109 / 109 / 109 % | 110 % | 113 % |
  > | Maximum + Display Sync | ~7.9 M | — | — | 109 % | 113 % | 113 % |
  >
  > - **2× is exactly 2.00× Original on all three CPUs**, and idles like
  >   Original: ~33 % against Maximum's 110–113 % at an idle Workbench.
  >   That is the heat difference Mirco feels.
  > - Maximum pegs a host core even with the guest idle, as predicted
  >   (`cpu_idle=0`). In the simulator, Display Sync did not change that.
  >   The ~1/3 saving it gave in August was measured on the M4 iPad, where
  >   the display actually paces frames. Device test outstanding.
  > - With MMU, Original is twice no-MMU Original (740k against 370k): the
  >   128-step mask rounds the MMU base multiplier 341 down to 256. That is
  >   WinUAE's own behaviour, unchanged by this work.
  > - *The 105 % busy for 040+MMU Original is out of line with its 2× run
  >   (87 %); the sample window includes the last seconds of boot. Treat
  >   the "busy" column as noisy and the idle columns as the clean ones.
  > - **Trap found while measuring:** a config without `cycle_exact` lines
  >   (the QA image's) runs the 68040 `~cycle-exact`, where WinUAE ignores
  >   both `cpu_speed` and `cpu_throttle`: every step scored identically
  >   (740,741). Machines written by the Machine panel set `cycle_exact=false`
  >   for 020+, so this only bites hand-made or imported configs; the speed
  >   picker would silently do nothing there.

  Original entry: replace the binary Speed toggle: Performance
  (today's cpu max + vsync off), Balanced (cpu max + vsync on, ~1/3
  energy cut — measured 38% thread-block; proposed default), Authentic
  (m68k_speed=0 real pacing + vsync on — longest battery AND correct
  speed for unregulated games). Auto-downshift on iOS Low Power Mode,
  always visibly (menu label change). Nothing removed; defaults decide
  perception — keep Performance one tap away. 8414a8e added the
  `cpu_idle` config key, but left the default at 0: the measured
  effect oscillates (sleepmode arms and resets) and needs tuning.

  > **Why it oscillates — the arithmetic, measured 2026-08-22.**
  > `custom.cpp` `vsync_handler_render()` computes
  > `mv = 12 - cpu_idle / 15` and only arms the sleep when
  > `mv >= 1 && mv <= 11`. At the shipped `cpu_idle = 0`, `mv` is 12 —
  > outside the band — so `reset_cpu_idle()` runs on **every frame** and
  > the host never sleeps at all. Inside the band the scale is inverted
  > and narrow: `cpu_idle=15` gives a 0% stopped-lines threshold (sleeps
  > almost always), `cpu_idle=150` gives 90% (sleeps almost never).
  > Tuning this means picking a point on a 10-step scale where the two
  > ends are "always" and "never" — hence the oscillation. Confirmed on
  > device: both the iPad config and the Mac "Designed for iPad"
  > container run `cpu_speed=max` with no `cpu_idle` line, so neither
  > ever idles the host while the guest sits in STOP.
  > `docs/FINDINGS-2026-08-19.md` §7.

  > **2× / 3× steps: what WinUAE offers, read 2026-12-11 (Mirco asked for
  > in-between speeds; heat on his Duo at Maximum).**
  > The key is `cpu_throttle` (`m68k_speed_throttle`, float, `cfgfile.cpp`
  > 6574), WinUAE's own CPU speed slider (`win32gui.cpp` 13739: slider × 100,
  > range −9…+50 in approximate mode, −9…0 in fastest mode). It means two
  > different things:
  > - With `cpu_speed=real` (approximate, not cycle-exact) it scales the
  >   cycle cost per instruction, `newcpu.cpp` 2149:
  >   `cycles_mult = base * 1000 / (1000 + throttle)`. So `cpu_throttle=1000`
  >   = 2× real speed and `2000` = 3×, paced to real time like Original. A
  >   true capped multiple, exactly what was asked for.
  > - **But** `newcpu.cpp` 2167 then rounds `cycles_mult` down to a multiple
  >   of 128 (`&= ~0x7f`, minimum 0x80), out of `CYCLES_DIV` 8192. The bases
  >   are small for 020+, so the steps are coarse:
  >
  >   | CPU (Amigo config) | base → masked | `1000` gives | `2000` gives |
  >   |---|---|---|---|
  >   | 68020/030, no MMU | 1024 | 512 = **2×** | 341→256 = **4×** |
  >   | 68030 + MMU | 682→640 | 341→256 = 2.5× | 227→128 = 5× |
  >   | 68040/060, no MMU | 512 | 256 = **2×** | 170→128 = **4×** |
  >   | 68040/060 + MMU (Turbo, RTG presets) | 341→256 | 170→128 = **2×** | 113→128 = **2×** |
  >   | 68000 (A500) | cycle-exact: throttle ignored (`!cpu_cycle_exact`) | — | — |
  >
  >   **3× exists on no CPU Amigo offers**, and on the 040/060+MMU presets,
  >   the ones that ship with Maximum and run hot, 2× is the ceiling.
  > - With `cpu_speed=max` a *negative* throttle caps the share of each
  >   frame the host spends emulating the CPU (`custom.cpp` 4692:
  >   `max = vstb * (1000 + throttle) / 1000`), e.g. `-500` = half. That
  >   bounds heat directly, but the guest speed it gives depends on the
  >   host, so it cannot be labelled "2×".
  >
  > Options reported to Thomas; **he chose (a)** the same day: (a) ship
  > Original / 2× / Maximum: 2× is clean on every non-68000 CPU; (b) a core patch making
  > `cycles_mult` finer (drop the mask or raise `CYCLES_DIV`), which is
  > inventing, and why the mask exists is unknown; (c) host-capped steps
  > ("Maximum, half power") via the negative throttle. Code reading only:
  > the table is arithmetic from the source, not yet confirmed with
  > amibench in the guest, and no CPU % was measured.
- [x] Idle throttle — landed in 8414a8e (vsync_isdone returns -2 when
  vsynced so the host actually idles).
- [x] Skip present when the emulated framebuffer is unchanged — landed
  in 8414a8e (static-frame skip, ~30% of samples on an idle RTG
  Workbench).

## Product hygiene

- [x] **"Why won't it boot?" setup check — `feature/boot-check` (2026-09-08).**
  `BootCheck.swift`: a read-only diagnosis reached from *Controls & Help*
  and from the disk panel ("Disk not booting? Check setup…"), presented as
  a form sheet through the same `modalActive` route as the document
  picker. It reads the ROM header (0x1114/0x1111 magic, version word at
  offset 12, Cloanto `AMIROMTYPE1` and whether `rom.key` is beside it),
  the ADF boot block (size, "DOS" magic, end-around-carry checksum, blank),
  the machine from `ConfigStore.currentMachine()` and the mounted drives,
  and reports mismatches in order of severity with a Copy button for
  support mail. **Never writes a preference** — the DF1/RTG lesson.
  Verified against real files: an A1200 3.2 ROM reads 47.96; Workbench
  3.1 Install, 3.0 Workbench and 2.05 disks verify as bootable; the 3.0
  Extras data disk fails the checksum, as it should. Not yet run on the
  device — the sheet-over-PassthroughWindow path is the untested part.
  Absorbs the two items below.
- [x] Warn when an HDF is mounted but no RTG board is configured (the
  "never boots in RTG" fresh-install footgun). — in the boot check above,
  as a read-only warning.
- [ ] Device-independent RTG mode list (host-derived modes get index-based
  IDs → guest screenmodes break when a setup moves between devices).
- [x] **Onboarding documentation — `docs/new-user-onboarding` (2026-09-08).**
  `USER_GUIDE.md` now opens with *Five minutes to your first Amiga* by
  goal, a which-Kickstart table and a troubleshooting section led by the
  insert-disk-hand symptom; `HelpPanel` starts with *Getting started* and
  *Disk not booting?*; the Kickstart picker says when a ROM is present but
  AROS is still selected. Two code fixes rode along: `MediaImport` now
  routes `rom.key` into Kickstarts (the Cloanto decoder is compiled into
  the core but the in-app importer dropped the key), and the import notice
  for a ROM says to select it. Motivated by the two 2★ reviews, both of
  which stopped at exactly these steps.

## Performance (carried from roadmap)

- [x] **Baseline measured against real hardware (2026-08-22).** One
  `-m68000` binary, cross-compiled with amiga-gcc and self-timed with
  `DateStamp`, run on the iPad guest and on the A4000/060 over amiagent.
  Amigo is **4.9x** a real 68060 on integer code, **13.2x** on Fast RAM
  memcpy, and **103x** on Chip RAM — Chip and Fast are *identical* under
  emulation (no chipset contention), so chip-bound software gains far
  more than the CPU figure suggests. Storage is not a bottleneck: the
  hardfile matches the RAM disk at ~34 MB/s. Full method, source and the
  two false findings it produced first: `docs/FINDINGS-2026-08-19.md` §7.
- [ ] Emulation on its own thread (structural lever if benchmarks demand).
- [ ] Root-cause the >8-bit RTG accelerated-blit bug (bisect the 8 ops),
  fix properly, offer upstream.
- [~] **Offer the whole patch set upstream — not pursuing proactively.**
  Not because Toni is uninvolved (he is not: see the RGA thread below),
  but because he does not need a firehose of port-side findings. The
  patch series is the record and he knows the repo. Original note: (iOS
  guards, RTG reset
  handler, mousehack mode-4 fix, toggle_rtg robustness).
- [ ] Try `gfxcard_multithread`.
- [ ] **Cheapen the MMU path (opened 2026-08-23).** MMU stays on by
  default, so the 2.23x is now a cost to attack rather than avoid. Code
  reading (`docs/PERFORMANCE-2026-08-23.md` §7) says most of it is not
  translation at all: `newcpu.cpp:1936` sets `m68k_pc_indirect = 1`
  whenever `mmu_model` is set, which drops the core off the "generic+
  direct" fast path (mode 0) that Amigo's other settings would otherwise
  qualify for — so every opcode fetch becomes a bank dispatch. Two
  levers, in order:
  1. [x] **Measured 2026-08-23.** Counters enabled in a throwaway build,
     then reverted.
  2. [x] **Widening the instruction page cache — DROPPED.** Measured miss
     rate is **0.04–0.29%**; it does not thrash. The reasoning was wrong:
     the cache holds a *page* and instruction fetch is sequential within
     one. Would have been a no-op change.
  3. [~] **Host base pointer — PROTOTYPED, +7% to +20.5%.** Branch
     `perf/mmu-hostptr` (`8779c39`), carried as
     `patches/0002-mmu-host-pointer-cache.patch`. Recovers ~a fifth of the
     MMU penalty on instruction-dense work (1.84x → ~1.53x). Reads only.
     **Not shippable yet:** a bank remap moving `baseaddr` without an ATC
     flush leaves a stale pointer — resolve before merging. Writes are the
     obvious next gain (`set` gained least, +7.1%).

  Full numbers and method: `docs/PERFORMANCE-2026-08-23.md` §8.
