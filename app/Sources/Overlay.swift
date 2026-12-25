// Native control overlay hosted on top of SDL's UIKit window.
//
// SDL owns the root view controller; we attach a UIHostingController as a
// child. The emulator loop starves the main runloop (SDL pumps it briefly
// each frame), so UIKit modal presentation is unreliable here — the menu is
// therefore a plain SwiftUI state-driven panel, and the hosting view is
// resized to exactly fit the visible content so it never blocks emulator
// touches outside itself.

import SwiftUI
import UIKit

#if DEBUG && targetEnvironment(simulator)
private let advanceSimulatedFold = Notification.Name("de.amiga-imager.uae.advanceSimulatedFold")
#endif

@_cdecl("ipaduae_install_overlay")
public func ipaduae_install_overlay() {
    FileHandle.standardError.write("iPadUAE: overlay install dispatched\n".data(using: .utf8)!)
    DispatchQueue.main.async { OverlayInstaller.shared.installWhenReady() }
}

/// A window that only claims touches landing on actual overlay content;
/// everything else falls through to SDL's window below.
///
/// SwiftUI hosts all controls in one flat _UIHostingView (gestures, not
/// subviews), so hit-view identity cannot distinguish a button from empty
/// background. Instead, the SwiftUI content reports the global frames of
/// its interactive elements (see .interactiveArea) and the window claims
/// only touches inside those rects.
final class PassthroughWindow: UIWindow {
    /// Touching a button must not take the iOS keyboard away from SDL's
    /// window. Otherwise as usual: text fields in the panels need this
    /// window to be key.
    override var canBecomeKey: Bool {
        !(OverlayState.shared.systemKeyboard && OverlayState.shared.showKeyboard)
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        // A presented modal (the document picker) covers the screen and
        // reports no interactive rects of its own — keep filtering and it
        // would be visible but untouchable.
        // On iPhone a mouse click arrives twice, as a button and as a touch:
        // tell the core when the touch is ours, so it drops the button.
        if OverlayState.shared.modalActive {
            ipaduae_overlay_touched()
            return super.hitTest(point, with: event)
        }
        let rects = OverlayState.shared.interactiveRects
        guard rects.values.contains(where: { $0.frame.insetBy(dx: -8, dy: -8).contains(point) }) else {
            return nil
        }
        let hit = super.hitTest(point, with: event)
        if hit != nil { ipaduae_overlay_touched() }
        return hit
    }
}

/// Reports a view's global frame into OverlayState so PassthroughWindow can
/// route touches; removes it when the view disappears. SwiftUI may build
/// the replacement before the old copy disappears (the Duo's side column
/// changing sides), so a copy only removes the entry it wrote itself.
struct InteractiveArea: ViewModifier {
    let id: String
    @State private var owner = UUID()
    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGRect.self) { geo in
                geo.frame(in: .global)
            } action: { frame in
                OverlayState.shared.interactiveRects[id] = (owner, frame)
            }
            .onDisappear {
                guard OverlayState.shared.interactiveRects[id]?.owner == owner else { return }
                OverlayState.shared.interactiveRects.removeValue(forKey: id)
            }
    }
}

extension View {
    func interactiveArea(_ id: String) -> some View {
        modifier(InteractiveArea(id: id))
    }
}

/// Root controller of the overlay window. The overlay window sits above
/// SDL's, and iOS asks this controller about the status bar: overriding
/// prefersStatusBarHidden here alone hides it (simulator, 2026-12-11; SDL's
/// controller unchanged). The home indicator could not be settled in the
/// simulator (it stayed visible with this override and with SDL's own
/// SDL_IOS_HIDE_HOME_INDICATOR=1 alike), so it is requested here, where
/// iOS takes the status bar answer from. Screen-edge gesture deferral is
/// left to SDL's controller, as before.
final class OverlayHostingController: UIHostingController<OverlayRoot> {
    override var prefersStatusBarHidden: Bool { !OverlayState.shared.showStatusBar }
    override var preferredStatusBarUpdateAnimation: UIStatusBarAnimation { .fade }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
}

final class OverlayInstaller {
    static let shared = OverlayInstaller()
    private var overlayWindow: PassthroughWindow?

    func statusBarPreferenceChanged() {
        overlayWindow?.rootViewController?.setNeedsStatusBarAppearanceUpdate()
    }

    func installWhenReady() {
        guard overlayWindow == nil else { return }
        guard let scene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first(where: { !$0.windows.isEmpty }) else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.installWhenReady() }
            return
        }
        FileHandle.standardError.write("iPadUAE: overlay installing on scene\n".data(using: .utf8)!)
        NSLog("iPadUAE overlay: installing overlay window on scene")
        // Apply persisted display preferences to the core.
        ipaduae_set_safe_area(OverlayState.shared.fullscreenDisplay ? 0 : 1)
        // RTG acceleration: the core uses it for 8-bit modes only and
        // draws everything else the correct way (GitHub #6). No switch.
        ipaduae_set_rtg_accel(1)
        ipaduae_set_vsync(OverlayState.shared.vsync ? 1 : 0)
        ipaduae_set_external_display(OverlayState.shared.externalDisplay ? 1 : 0)
        let host = OverlayHostingController(rootView: OverlayRoot { _ in })
        host.view.backgroundColor = .clear
        let window = PassthroughWindow(windowScene: scene)
        window.rootViewController = host
        window.windowLevel = .alert
        window.isHidden = false
        overlayWindow = window
        host.setNeedsStatusBarAppearanceUpdate()
        host.setNeedsUpdateOfHomeIndicatorAutoHidden()
        SideRailProbe.install(on: scene, below: window)
        PencilHoverDriver.shared.install(on: scene)
        installAutosave()
        installDebugHooks()
        // Controller routing prefs must be live before the first
        // connect event, not first panel-open.
        ControllerPanel.applyStored()
        // Free the cursor keys: the joystick overlay starts hidden, so
        // the joyport drops kbd2 until the user shows it (didSet keeps
        // the core in sync from then on).
        ipaduae_set_kbd_joystick(OverlayState.shared.showJoystick ? 1 : 0)
        OverlayState.shared.applyPictureMode()
        ipaduae_set_crt(Int32(OverlayState.shared.crtLevel))
        // Drops land on SDL's view, under the overlay window — the
        // overlay rejects touches outside its own controls.
        MediaDropDelegate.shared.install(on: scene)
        FloppyHaptics.shared.startIfEnabled()
        CloudSync.sync()
        NotificationCenter.default.addObserver(
            forName: UIApplication.didBecomeActiveNotification,
            object: nil, queue: .main) { _ in
            CloudSync.sync()
            ImagerHandoff.checkInbox()
        }
        // An image from Amiga Imager may be waiting (cold launch via
        // amigo://import — SDL swallows the URL itself). The core is up by
        // now, so pausing goes through pausemode from here on.
        ipaduae_mark_core_running()
        ImagerHandoff.checkInbox()
        LowPowerSpeed.shared.start()


        // The overlay only installs once SDL's window (and thus video) is
        // up; 30s beyond that counts as a stable boot, so a crash later on
        // won't roll back the last machine/media change.
        DispatchQueue.main.asyncAfter(deadline: .now() + 30) {
            ConfigStore.markBootStable()
        }
    }



    // Autosave (quick-state slot 0): every 5 minutes while running, and a
    // best-effort save when the app is backgrounded (the queued save runs
    // if the emulator gets a few more frames during the transition).
    private var autosaveTimer: Timer?

    private func installAutosave() {
        // Deliberately does NOT sync: the autosave slot is several MB and
        // is rewritten every five minutes forever, so syncing here meant a
        // multi-megabyte upload every five minutes for as long as the app
        // was open. The handoff moment that actually matters is putting
        // the device down, which is willResignActive below.
        let timer = Timer(timeInterval: 300, repeats: true) { _ in
            ipaduae_state_op(0, 1)
        }
        RunLoop.main.add(timer, forMode: .common)
        autosaveTimer = timer
        NotificationCenter.default.addObserver(
            forName: UIApplication.willResignActiveNotification,
            object: nil, queue: .main) { _ in
            ipaduae_state_op(0, 1)
            // One upload when the device is put down — the "stop here,
            // carry on over there" moment the sync exists for.
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { CloudSync.sync() }
        }
    }

    // DEBUG: lets automated tests drive the menu without synthetic touches
    // (simulator host clicks need Accessibility permission we may not have):
    //   xcrun simctl spawn <sim> notifyutil -p de.amiga-imager.uae.toggleMenu
    #if DEBUG
    static func runDebugMouseScript() {
        let url = ConfigStore.winuaeDir.appendingPathComponent("debug-mouse.txt")
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { return }
        var delay = 0.0
        for line in text.split(separator: "\n") {
            let f = line.split(separator: " ").map(String.init)
            guard let op = f.first else { continue }
            let x = f.count > 1 ? Float(f[1]) ?? 0 : 0
            let y = f.count > 2 ? Float(f[2]) ?? 0 : 0
            switch op {
            case "wait": delay += Double(x) / 1000
            default:
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                    switch op {
                    case "move": ipaduae_debug_mouse(0, x, y)
                    case "down": ipaduae_debug_mouse(1, x, y)
                    case "up": ipaduae_debug_mouse(2, x, y)
                    case "tdown": ipaduae_debug_mouse(3, x, y)
                    case "tup": ipaduae_debug_mouse(4, x, y)
                    case "mouse": ipaduae_debug_mouse(5, x, 0)
                    case "rel": ipaduae_debug_mouse(6, x, y)
                    case "rdown": ipaduae_debug_mouse(7, x, y)
                    case "rup": ipaduae_debug_mouse(8, x, y)
                    case "overlay": ipaduae_overlay_touched()
                    case "sync": ipaduae_debug_click_sync(Int32(x))
                    default: break
                    }
                }
            }
        }
    }
    #endif

    private func installDebugHooks() {
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        let name = "de.amiga-imager.uae.toggleMenu" as CFString
        CFNotificationCenterAddObserver(center, nil, { _, _, _, _, _ in
            DispatchQueue.main.async {
                NSLog("iPadUAE overlay: debug toggleMenu received")
                OverlayState.shared.expanded.toggle()
            }
        }, name, nil, .deliverImmediately)

        #if DEBUG
        // Mouse script: Documents/debug-mouse.txt, one step per line:
        // "move x y", "down x y", "up x y" (window points), "wait ms",
        // "mouse 0|1" (pretend one is attached, iPhone), "rel dx dy",
        // "rdown", "rup", "overlay" (a touch on Amigo's own UI),
        // "sync 0|1" (the 1:1 click-ordering fix). Real SDL events, so the
        // whole button path runs.
        // Crash on purpose, to check the crash record in amigo-log.txt.
        let crashName = "de.amiga-imager.uae.debugCrash" as CFString
        CFNotificationCenterAddObserver(center, nil, { _, _, _, _, _ in
            DispatchQueue.main.async {
                ipaduae_log_event("debug crash requested")
                let empty: [Int] = []
                _ = empty[Int.random(in: 1...2)]
            }
        }, crashName, nil, .deliverImmediately)
        let mouseName = "de.amiga-imager.uae.debugMouse" as CFString
        CFNotificationCenterAddObserver(center, nil, { _, _, _, _, _ in
            DispatchQueue.main.async { OverlayInstaller.runDebugMouseScript() }
        }, mouseName, nil, .deliverImmediately)
        #endif

        // Which controls PassthroughWindow lets touches through to.
        let areasName = "de.amiga-imager.uae.logAreas" as CFString
        CFNotificationCenterAddObserver(center, nil, { _, _, _, _, _ in
            DispatchQueue.main.async {
                ipaduae_log_event("areas " + OverlayState.shared.interactiveRects.keys.sorted().joined(separator: " "))
            }
        }, areasName, nil, .deliverImmediately)

        // What a tap on the Fit/Fill button does, for recording the zoom.
        let zoomName = "de.amiga-imager.uae.toggleZoom" as CFString
        CFNotificationCenterAddObserver(center, nil, { _, _, _, _, _ in
            DispatchQueue.main.async { OverlayState.shared.togglePictureZoom() }
        }, zoomName, nil, .deliverImmediately)

        // Same idea for the disk panel (TestFlight 0.8.2: a crash reported
        // on tapping the disk button shortly after launch).
        let diskName = "de.amiga-imager.uae.toggleDisk" as CFString
        CFNotificationCenterAddObserver(center, nil, { _, _, _, _, _ in
            DispatchQueue.main.async {
                NSLog("iPadUAE overlay: debug toggleDisk received")
                withAnimation(.easeOut(duration: 0.15)) { OverlayState.shared.diskExpanded.toggle() }
            }
        }, diskName, nil, .deliverImmediately)

        let insertName = "de.amiga-imager.uae.insertFirstFloppy" as CFString
        CFNotificationCenterAddObserver(center, nil, { _, _, _, _, _ in
            DispatchQueue.main.async {
                let dir = ConfigStore.winuaeDir.appendingPathComponent("Floppies")
                let first = ConfigStore.mediaFiles(in: dir,
                                                   extensions: ["adf", "adz", "dms"]).first
                if let first {
                    NSLog("iPadUAE overlay: debug insert DF0 %@", first.path)
                    ipaduae_insert_floppy(0, first.path)
                } else {
                    NSLog("iPadUAE overlay: debug insert DF0 — no images found")
                }
            }
        }, insertName, nil, .deliverImmediately)

        // Dismisses an Amiga system requester (LAmiga+B) and types "dir\n" —
        // used to verify the virtual-key path end to end in the simulator.
        let kbName = "de.amiga-imager.uae.toggleKeyboard" as CFString
        CFNotificationCenterAddObserver(center, nil, { _, _, _, _, _ in
            DispatchQueue.main.async { OverlayState.shared.showKeyboard.toggle() }
        }, kbName, nil, .deliverImmediately)

        let joyName = "de.amiga-imager.uae.toggleJoystick" as CFString
        CFNotificationCenterAddObserver(center, nil, { _, _, _, _, _ in
            DispatchQueue.main.async { OverlayState.shared.showJoystick.toggle() }
        }, joyName, nil, .deliverImmediately)

        #if DEBUG && targetEnvironment(simulator)
        if ProcessInfo.processInfo.environment["AMIGO_SIMULATED_FOLD"] != nil {
            CFNotificationCenterAddObserver(center, nil, { _, _, _, _, _ in
                DispatchQueue.main.async {
                    NotificationCenter.default.post(name: advanceSimulatedFold, object: nil)
                }
            }, advanceSimulatedFold.rawValue as CFString, nil, .deliverImmediately)
        }
        #endif

        let hdfName = "de.amiga-imager.uae.mountFirstHDF" as CFString
        CFNotificationCenterAddObserver(center, nil, { _, _, _, _, _ in
            DispatchQueue.main.async {
                if let first = ConfigStore.files(in: ConfigStore.hardDrivesDir,
                                                 extensions: ["hdf", "hdz", "vhd"]).first {
                    NSLog("iPadUAE overlay: debug mount HDF %@", first.path)
                    ConfigStore.mountHardfile(url: first)
                } else {
                    NSLog("iPadUAE overlay: debug mount HDF — none found")
                }
            }
        }, hdfName, nil, .deliverImmediately)

        let typeName = "de.amiga-imager.uae.typeDirTest" as CFString
        CFNotificationCenterAddObserver(center, nil, { _, _, _, _, _ in
            DispatchQueue.main.async {
                NSLog("iPadUAE overlay: debug typeDirTest")
                sendKeyTap(SC.b, delay: 0.0, modifier: SC.lamiga)   // cancel requester
                sendKeyTap(SC.d, delay: 1.0)
                sendKeyTap(SC.i, delay: 1.3)
                sendKeyTap(SC.r, delay: 1.6)
                sendKeyTap(SC.ret, delay: 2.0)
            }
        }, typeName, nil, .deliverImmediately)
    }
}

/// Shared observable state so debug hooks can drive the menu.
final class OverlayState: ObservableObject {
    static let shared = OverlayState()
    @Published var expanded = false {
        didSet {
            guard expanded != oldValue else { return }
            ipaduae_log_event(expanded ? "menu open" : "menu closed")
            // The menu needs the room, and its text fields the keyboard.
            if expanded && systemKeyboard { showKeyboard = false }
        }
    }
    @Published var showKeyboard = false {
        didSet {
            if showKeyboard != oldValue { keyboardOpenedForTabletop = false }
            if systemKeyboard { SystemKeyboard.setVisible(showKeyboard) }
        }
    }
    /// Which keyboard the keyboard button brings up: the Amiga one drawn
    /// by Amigo (default), or the standard iOS one (SystemKeyboard).
    @Published var systemKeyboard = UserDefaults.standard.bool(forKey: "systemKeyboard") {
        didSet {
            guard systemKeyboard != oldValue else { return }
            UserDefaults.standard.set(systemKeyboard, forKey: "systemKeyboard")
            SystemKeyboard.setVisible(systemKeyboard && showKeyboard)
            applyPictureInset()
        }
    }
    /// The Amiga keyboard is on screen, as opposed to the iOS one.
    var showAmigaKeyboard: Bool { showKeyboard && !systemKeyboard }

    /// Fraction of the window the docked iOS keyboard covers.
    private var systemKeyboardInset: CGFloat = 0

    func setSystemKeyboardInset(_ fraction: CGFloat) {
        guard abs(fraction - systemKeyboardInset) > 0.001 else { return }
        systemKeyboardInset = fraction
        applyPictureInset()
    }
    /// Showing the joystick overlay also puts keyboard layout B (cursor
    /// keys + right Ctrl) on the Amiga joystick port — the overlay sends
    /// those scancodes. Hidden, the port drops to "none" so cursor keys
    /// type as cursor keys (a controller assignment overrides either way).
    @Published var showJoystick = false {
        didSet { ipaduae_set_kbd_joystick(showJoystick ? 1 : 0) }
    }
    @Published var showFKeys = false
    @Published var showNumpad = false
    @Published var fullscreenDisplay = UserDefaults.standard.bool(forKey: "fullscreenDisplay")
    @Published var showLEDs = UserDefaults.standard.object(forKey: "showLEDs") as? Bool ?? true
    @Published var vsync = UserDefaults.standard.object(forKey: "vsync") as? Bool ?? false

    func setVsync(_ on: Bool) {
        vsync = on
        UserDefaults.standard.set(on, forKey: "vsync")
        ipaduae_set_vsync(on ? 1 : 0)
    }
    /// iOS status bar (clock, battery) over the picture. Off by default:
    /// the emulator is a full-screen app. OverlayHostingController reads it.
    @Published var showStatusBar = UserDefaults.standard.bool(forKey: "showStatusBar") {
        didSet {
            UserDefaults.standard.set(showStatusBar, forKey: "showStatusBar")
            OverlayInstaller.shared.statusBarPreferenceChanged()
        }
    }
    @Published var tabletMode = ConfigStore.tabletMode
    @Published var penPressure = ConfigStore.penPressure
    @Published var serialTablet = ConfigStore.serialTablet
    // Default OFF, matching the core's default — see unix_video_external_enabled
    // in video_sdl.cpp for why auto-detection must not run on the very first
    // boot before this preference has a chance to sync.
    @Published var externalDisplay = UserDefaults.standard.object(forKey: "externalDisplay") as? Bool ?? false
    /// How the picture meets the screen. Raw values are the core's.
    enum PictureMode: Int {
        /// Fills the area, distorts. The historical default.
        case stretch
        /// Keeps proportions, all of it visible, may leave black bars.
        case fit
        /// Keeps proportions, covers the area, crops the overhang.
        case fill
    }

    /// Half folded, the Duo has its own choice: the pane is a different shape.
    @Published private var flatPictureMode = OverlayState.savedPictureMode("pictureMode", old: "aspectFit", default: .stretch)
    @Published private var foldPictureMode = OverlayState.savedPictureMode("foldPictureMode", old: "foldAspectFit", default: .fit)
    private var appliedPictureMode: PictureMode?

    /// Up to 0.8.3 (20261218) there was only a Bool, fit or stretch.
    private static func savedPictureMode(_ key: String, old: String, default fallback: PictureMode) -> PictureMode {
        let defaults = UserDefaults.standard
        if let raw = defaults.object(forKey: key) as? Int, let mode = PictureMode(rawValue: raw) { return mode }
        if let fit = defaults.object(forKey: old) as? Bool { return fit ? .fit : .stretch }
        return fallback
    }

    var pictureMode: PictureMode { foldLayout == nil ? flatPictureMode : foldPictureMode }

    func setPictureMode(_ mode: PictureMode) {
        if foldLayout == nil {
            flatPictureMode = mode
            UserDefaults.standard.set(mode.rawValue, forKey: "pictureMode")
        } else {
            foldPictureMode = mode
            UserDefaults.standard.set(mode.rawValue, forKey: "foldPictureMode")
        }
        applyPictureMode(animated: !UIAccessibility.isReduceMotionEnabled)
    }

    /// The button: Fit and Fill. Stretch is only in the menu.
    func togglePictureZoom() { setPictureMode(pictureMode == .fit ? .fill : .fit) }

    /// Animated only when the user switches: the picture then glides for as
    /// long as the button fades (`zoomAnimation`).
    func applyPictureMode(animated: Bool = false) {
        // Above a keyboard the area is wide and low: Fill would crop the
        // very lines being typed.
        let aboveKeyboard = showKeyboard
            && (systemKeyboard ? systemKeyboardInset > 0 : foldLayout == nil && !keyboardOverlayStyle)
        let mode = pictureMode == .fill && aboveKeyboard ? .fit : pictureMode
        guard mode != appliedPictureMode else { return }
        appliedPictureMode = mode
        ipaduae_set_picture_mode(Int32(mode.rawValue), animated ? 1 : 0)
    }
    /// Classic keyboard style: translucent overlay on the full-bleed
    /// picture (the pre-0.7.1 look, default). Off = the picture lays out
    /// above the keyboard instead (portrait-friendly, no occlusion).
    @Published var keyboardOverlayStyle = UserDefaults.standard.object(forKey: "keyboardOverlayStyle") as? Bool ?? true
    /// Opacity of the input overlays (keyboard, numpad, F-keys, joystick).
    /// Floor of 0.25 keeps them findable — invisible-but-touchable panels
    /// would eat emulator input with no visual explanation.
    @Published var overlayOpacity = UserDefaults.standard.object(forKey: "overlayOpacity") as? Double ?? 1.0
    /// True while a UIKit modal is presented over the overlay window.
    /// Read by PassthroughWindow.hitTest on every touch.
    var modalActive = false

    /// CRT scanline strength, 0 = off … 3 = heavy.
    @Published var crtLevel = UserDefaults.standard.object(forKey: "crtLevel") as? Int ?? 0 {
        didSet {
            UserDefaults.standard.set(crtLevel, forKey: "crtLevel")
            ipaduae_set_crt(Int32(crtLevel))
        }
    }

    /// Emulated floppy drives, 1…4. DF2/DF3 only appear in the menu once
    /// the count reaches them.
    ///
    /// Deliberately has NO didSet. An earlier version wrote the config
    /// from here, which meant merely *reading* a machine and mirroring it
    /// wrote an inferred value back — and silently disabled DF1 on every
    /// stock setup. This property mirrors the core; only an explicit user
    /// action (applyFloppyDrives) is allowed to change the machine.
    @Published var floppyDrives = ConfigStore.configuredFloppyDrives

    /// Apply a user-chosen drive count, then mirror it. The only path
    /// that writes floppyNtype.
    func applyFloppyDrives(_ count: Int) {
        ConfigStore.setFloppyDrives(count)
        floppyDrives = count
    }

    /// Re-read the drive count after something else changed the machine
    /// (loading a saved setup). Read-only — writes nothing back.
    func refreshFloppyDrivesFromConfig() {
        floppyDrives = ConfigStore.configuredFloppyDrives
    }

    /// Tick the drive on each floppy step. Hardware-gated: only devices
    /// with a Taptic Engine can play it at all.
    @Published var floppyHaptics = FloppyHaptics.enabled {
        didSet { FloppyHaptics.enabled = floppyHaptics }
    }

    /// Amiga-side clipboard sharing. Read from the config, which is the
    /// truth the core booted with — the Amiga starts its clipboard task at
    /// boot, so this cannot be flipped live.
    @Published var clipboardSharing = ConfigStore.currentValue("clipboard_sharing") == "true"

    /// Changing it rewrites the config and restarts, through the same
    /// crash-safe path as any other machine change.
    func setClipboardSharing(_ on: Bool) {
        clipboardSharing = on
        ConfigStore.setClipboardSharing(on)
    }

    /// Emulated floppy speed, mirrored from the core. No didSet: only
    /// applyFloppySpeed() may change the machine.
    @Published var floppySpeed = ConfigStore.currentFloppySpeed

    func applyFloppySpeed(_ speed: Int) {
        ConfigStore.setFloppySpeed(speed)
        floppySpeed = speed
    }

    /// Measured height of the on-screen keyboard, so the quick-controls
    /// button can sit clear of it instead of over the top row of keys.
    /// Published when the keyboard's measured height changes by over half a point.
    @Published var keyboardHeight: CGFloat = 0

    /// Fraction of the window height the keyboard covers, for the
    /// "Screen above" keyboard style. Fed to the core via applyPictureInset.
    var keyboardInset: CGFloat = 0

    @Published private(set) var foldLayout: FoldLayout?
    private var keyboardOpenedForTabletop = false

    func setFoldLayout(_ layout: FoldLayout?) {
        guard layout != foldLayout else { return }
        let wasTabletop = foldLayout?.posture == .tabletop
        let isTabletop = layout?.posture == .tabletop
        foldLayout = layout
        ipaduae_log_event("fold \(layout.map { "\($0.posture)" } ?? "none")")

        if isTabletop && !wasTabletop && !showKeyboard {
            showKeyboard = true
            keyboardOpenedForTabletop = true
        } else if wasTabletop && !isTabletop && keyboardOpenedForTabletop {
            showKeyboard = false
        }

        let description = layout.map { "\($0.posture.rawValue) \(NSCoder.string(for: $0.crease))" }
        NSLog("iPadUAE fold: %@", description ?? "none")
        applyPictureInset()
    }

    /// The Duo's side column, nil everywhere else. Set by SideRailProbe.
    @Published private(set) var sideRail: SideRail?
    private var pendingRail: (rail: SideRail, work: DispatchWorkItem)?

    /// iOS reports the column free as soon as it starts hiding the clock and
    /// the Live Activities, but fades them out for another quarter second.
    /// Moving up at once put the buttons underneath them, so wait, then
    /// glide. Making room for them stays immediate.
    ///
    /// Only at the top, where iOS draws them. At the bottom there is only the
    /// camera, which does not fade: right after the Duo unfolds iOS still
    /// reports it there for a moment, and gliding made the keyboard and disk
    /// buttons travel from the middle of the column into the corner.
    func setSideRail(_ rail: SideRail?) {
        // Every layout pass asks again; that must not restart the wait.
        if let pendingRail, pendingRail.rail == rail { return }
        pendingRail?.work.cancel()
        pendingRail = nil
        guard rail != sideRail else { return }
        if let rail, let old = sideRail, rail.onlyFreesSpace(since: old), rail.top < old.top {
            if rail.bottom != old.bottom { applySideRail(rail.keepingTop(of: old)) }
            let work = DispatchWorkItem { [weak self] in
                withAnimation(UIAccessibility.isReduceMotionEnabled ? nil : .easeInOut(duration: 0.3)) {
                    self?.applySideRail(rail)
                }
            }
            pendingRail = (rail, work)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45, execute: work)
        } else {
            applySideRail(rail)
        }
    }

    private func applySideRail(_ rail: SideRail?) {
        pendingRail = nil
        sideRail = rail
        ipaduae_log_event("side column \(rail.map { "\($0.edge) \(Int($0.width)) top \(Int($0.top)) bottom \(Int($0.bottom))" } ?? "none")")
    }

    func applyPictureInset() {
        if let layout = foldLayout {
            ipaduae_set_picture_insets(Float(min(0.7, max(layout.bottomInset, systemKeyboardInset))),
                                       Float(layout.rightInset))
        } else {
            // The iOS keyboard is opaque: the picture always goes above it.
            let bottom = systemKeyboard ? systemKeyboardInset
                : (showKeyboard && !keyboardOverlayStyle ? keyboardInset : 0)
            ipaduae_set_picture_insets(Float(min(0.7, max(0, bottom))), 0)
        }
        applyPictureMode()
    }

    /// Quick-controls cluster expanded (the extra overlay toggles).
    /// Auto-fire rate for the virtual joystick's FIRE button, in shots
    /// per second. 0 = off (hold means hold, the classic behaviour).
    ///
    /// Requested in Smurfy2000's 5★ review: "some enhancement to the
    /// virtual joystick would perhaps improve use ability (UI
    /// enhancements and auto fire support)".
    @Published var autoFireRate = UserDefaults.standard.object(forKey: "autoFireRate") as? Int ?? 0 {
        didSet { UserDefaults.standard.set(autoFireRate, forKey: "autoFireRate") }
    }

    @Published var quickExpanded = false
    @Published var quickDisplayExpanded = false

    /// Disk panel (bottom-right) expanded.
    @Published var diskExpanded = false {
        didSet { if diskExpanded != oldValue { ipaduae_log_event(diskExpanded ? "disk panel open" : "disk panel closed") } }
    }

    /// Transient confirmation after a drag & drop or in-app import.
    @Published var importNotice: String?
    private var importNoticeWork: DispatchWorkItem?

    func scheduleImportNoticeDismissal() {
        importNoticeWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            withAnimation { self?.importNotice = nil }
        }
        importNoticeWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0, execute: work)
    }

    /// Global frames of touch-interactive overlay elements, keyed by id.
    /// Read by PassthroughWindow.hitTest on every touch; written from
    /// SwiftUI geometry callbacks. Main-thread only.
    var interactiveRects: [String: (owner: UUID, frame: CGRect)] = [:]

    /// Shown once, on a genuinely fresh install: with no hard drive and no
    /// floppy configured, AROS boots to its own "Waiting for bootable
    /// media" screen — legitimate, but a static logo with a small unlabeled
    /// gear icon reads as "this does nothing" to anyone who doesn't
    /// recognize an Amiga boot sequence (this is what an App Review
    /// rejection screenshot actually showed). Dismissed for good the first
    /// time the menu is opened.
    @Published var showFirstRunHint =
        !UserDefaults.standard.bool(forKey: "hasOpenedMenuOnce")
        && !ConfigStore.isHardfileMounted
        && (ConfigStore.currentValue("floppy0") ?? "").isEmpty

    func dismissFirstRunHint() {
        guard showFirstRunHint else { return }
        showFirstRunHint = false
        UserDefaults.standard.set(true, forKey: "hasOpenedMenuOnce")
    }

    /// Set when startup rolled default.uae back to the last good config
    /// because the previous session crashed (or restart-looped) before its
    /// first stable boot after a machine/media change.
    @Published var showRecoveryNotice =
        UserDefaults.standard.bool(forKey: ConfigStore.recoveredKey)

    func dismissRecoveryNotice() {
        guard showRecoveryNotice else { return }
        showRecoveryNotice = false
        UserDefaults.standard.removeObject(forKey: ConfigStore.recoveredKey)
    }
}

/// Sends a scancode press+release with a small gap so the emulated 50Hz
/// input polling reliably observes it; used by debug hooks and macros.
func sendKeyTap(_ code: Int, delay: Double, modifier: Int? = nil) {
    DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
        if let m = modifier { ipaduae_send_key(Int32(m), 1) }
        ipaduae_send_key(Int32(code), 1)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            ipaduae_send_key(Int32(code), 0)
            if let m = modifier { ipaduae_send_key(Int32(m), 0) }
        }
    }
}

struct OverlayRoot: View {
    let sizeChanged: (CGSize) -> Void
    @ObservedObject private var state = OverlayState.shared
    private var expanded: Bool { state.expanded }

    // The gear dims to a subtle ghost when idle so it doesn't block the
    // Amiga screen, and returns to full opacity on tap. A larger invisible
    // hit area keeps it easy to find even while faded.
    @State private var faded = false
    @State private var fadeWork: DispatchWorkItem?

    private func wake() {
        fadeWork?.cancel()
        withAnimation(.easeOut(duration: 0.2)) { faded = false }
        let work = DispatchWorkItem {
            withAnimation(.easeInOut(duration: 1.2)) { faded = true }
        }
        fadeWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.0, execute: work)
    }

    /// Faded buttons nearly vanish so they do not cover the picture. In the
    /// side column they cover nothing, so they stay readable there.
    private var idleOpacity: Double {
        state.sideRail != nil && state.foldLayout?.posture != .tabletop
            && !state.fullscreenDisplay ? 0.6 : 0.18
    }

    /// The menu button. `id` keeps the corner and tabletop copies apart in
    /// interactiveRects: when the posture changes, the old copy's
    /// onDisappear must not remove the new copy's rect.
    private func gearButton(id: String) -> some View {
        Button {
            state.expanded.toggle()
            state.dismissFirstRunHint()
            state.dismissRecoveryNotice()
            NSLog("iPadUAE overlay: menu %@", expanded ? "opened" : "closed")
            wake()
        } label: {
            OverlayCircle(icon: expanded ? "xmark" : "gearshape.fill", on: expanded)
        }
        .buttonStyle(.plain)
        // Stay fully visible (skip the idle fade) while the
        // first-run hint is pointing at this exact button.
        .accessibilityLabel(expanded ? "Close Menu" : "Menu")
        .opacity(expanded ? 1.0 : (faded && !state.showFirstRunHint ? idleOpacity : 0.85))
        .interactiveArea(id)
        .onAppear(perform: wake)
    }

    /// First-run hint, recovery notice, import notice — shown under the gear.
    @ViewBuilder private var notices: some View {
        if state.showFirstRunHint && !expanded {
            HStack(spacing: 6) {
                Text("Tap here to add a disk or hard drive")
                    .font(.footnote.weight(.medium))
                Image(systemName: state.sideRail == nil ? "arrow.turn.right.up"
                      : (state.sideRail?.edge == .leading ? "arrow.left" : "arrow.right"))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.red.opacity(0.85), in: RoundedRectangle(cornerRadius: 10))
            .shadow(radius: 6)
            .transition(.opacity)
        }

        if state.showRecoveryNotice && !expanded {
            HStack(spacing: 6) {
                Image(systemName: "arrow.uturn.backward.circle")
                Text("Undid the last machine/disk change —\nthe app couldn't start with it")
                    .font(.footnote.weight(.medium))
                    .multilineTextAlignment(.leading)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.orange.opacity(0.9), in: RoundedRectangle(cornerRadius: 10))
            .shadow(radius: 6)
            .transition(.opacity)
        }

        if let notice = state.importNotice, !expanded {
            HStack(spacing: 6) {
                Image(systemName: "tray.and.arrow.down.fill")
                Text(notice).font(.footnote.weight(.medium))
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color.black.opacity(0.75), in: RoundedRectangle(cornerRadius: 10))
            .shadow(radius: 6)
            .transition(.opacity)
        }
    }

    /// Tabletop strip: one row of 40 pt buttons at the top of the lower
    /// pane, plus the gap to what lies below it.
    static let tabletopStripHeight: CGFloat = 48

    /// Height the tabletop controls take at the top of the lower pane, so
    /// FoldInputPane keeps the keyboard and joystick below them.
    private func tabletopReserve(fold: FoldLayout) -> CGFloat {
        guard state.showFKeys else { return Self.tabletopStripHeight }
        let compact = fold.window.width < 620
        // FunctionKeyBar: 38 pt keys, 5 pt row gap, 6 pt padding.
        let fkeys: CGFloat = compact ? 2 * 38 + 5 + 12 : 38 + 12
        return Self.tabletopStripHeight + fkeys + 8
    }

    /// Every overlay control in tabletop posture, laid out in the lower
    /// pane with the same fold geometry FoldInputPane uses: the strip
    /// (display, keyboard toggles | disk, gear) at its top, panels opening
    /// downward from it, the F-key bar under it and the numpad in its
    /// bottom-right corner. Nothing is drawn above the crease, also with
    /// the keyboard and joystick hidden.
    private func tabletopControls(fold: FoldLayout) -> some View {
        GeometryReader { geo in
            let safeArea = geo.frame(in: .global)
            let pane = fold.inputPane(in: safeArea)
            // Room below the strip, inside the pane's vertical padding.
            let below = max(80, pane.height - 16 - Self.tabletopStripHeight)
            if !pane.isEmpty {
                ZStack(alignment: .top) {
                    HStack(alignment: .top, spacing: 8) {
                        QuickDisplay(faded: faded, wake: wake, placement: .strip)
                        QuickControls(faded: faded, wake: wake, placement: .strip)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    if state.showFKeys {
                        FunctionKeyBar(compact: fold.window.width < 620)
                            .interactiveArea("tt-fkeys")
                            .opacity(state.overlayOpacity)
                            .padding(.top, Self.tabletopStripHeight)
                    }

                    if state.showNumpad {
                        NumpadView()
                            .interactiveArea("tt-numpad")
                            .opacity(state.overlayOpacity)
                            .frame(maxWidth: .infinity, maxHeight: .infinity,
                                   alignment: .bottomTrailing)
                    }

                    // Last, so the open menu and disk panel draw over the rest.
                    HStack(alignment: .top, spacing: 8) {
                        QuickDisk(faded: faded, wake: wake, inlinePanelHeight: below)
                        VStack(alignment: .trailing, spacing: 8) {
                            gearButton(id: "tt-gear")
                            notices
                            if expanded {
                                ControlPanel()
                                    .frame(width: min(352, pane.width - 24 - 48))
                                    .frame(maxHeight: below)
                                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
                                    .shadow(radius: 8)
                                    .interactiveArea("tt-panel")
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .frame(width: pane.width, height: pane.height, alignment: .top)
                .offset(x: pane.minX - safeArea.minX, y: pane.minY - safeArea.minY)
            }
        }
        // Side by side, menu and disk panel would not fit the pane: one at
        // a time.
        .onChange(of: state.expanded) {
            if state.expanded { state.diskExpanded = false }
        }
        .onChange(of: state.diskExpanded) {
            if state.diskExpanded { state.expanded = false }
        }
    }

    private var bookTrailingInset: CGFloat {
        guard let fold = state.foldLayout, fold.posture == .book else { return 0 }
        // Measured from the window edge; the content already ends at the
        // side column.
        let column = state.sideRail?.edge == .trailing ? state.sideRail?.width ?? 0 : 0
        return fold.window.maxX - fold.crease.minX - column
    }

    /// The overlay controls in the Duo's side column. Top to bottom: menu
    /// and picture fit below the camera, keyboard and disk within thumb
    /// reach. Gear and disk keep the corners they have everywhere else, and
    /// the panels open next to the column.
    private func railControls(_ rail: SideRail, size: CGSize, insets: EdgeInsets) -> some View {
        let placement = OverlayPlacement.rail(rail)
        let top = max(8, rail.top - insets.top)
        let bottom = max(8, rail.bottom - insets.bottom)
        let panelHeight = max(80, size.height - 16)
        // The Apple keyboard takes half of the closed Duo in landscape. With
        // the camera in the column too, four buttons overlap: keep the menu
        // and the disks (the key row has its own hide key).
        let roomForAll = size.height - top - bottom >= 4 * OverlayCircle.target + 3 * 8
        return ZStack {
            if roomForAll {
                QuickDisplay(faded: faded, wake: wake, placement: placement, idleOpacity: idleOpacity)
                    .padding(.top, top + OverlayCircle.target + 8)
                QuickControls(faded: faded, wake: wake, placement: placement, idleOpacity: idleOpacity)
                    .padding(.bottom, bottom + OverlayCircle.target + 8)
            }
            gearButton(id: "rail-gear")
                .railColumn(rail)
                .padding(.top, top)
                .frame(maxWidth: .infinity, maxHeight: .infinity,
                       alignment: Alignment(horizontal: rail.horizontal, vertical: .top))
            QuickDisk(faded: faded, wake: wake, placement: placement, idleOpacity: idleOpacity,
                      railPanelHeight: panelHeight, railBottom: bottom)
            VStack(alignment: rail.horizontal, spacing: 8) {
                // Next to the gear the hint points at.
                notices.padding(.top, expanded ? 0 : top)
                if expanded {
                    ControlPanel()
                        .frame(width: min(352, size.width - rail.width - 16))
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
                        .shadow(radius: 8)
                        .interactiveArea("rail-panel")
                        .padding(.top, 8)
                }
            }
            .padding(rail.edgeSet, rail.width + 4)
            .padding(.bottom, 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity,
                   alignment: Alignment(horizontal: rail.horizontal, vertical: .top))
        }
        .onChange(of: state.expanded) {
            if state.expanded { state.diskExpanded = false }
        }
        .onChange(of: state.diskExpanded) {
            if state.diskExpanded { state.expanded = false }
        }
    }

    var body: some View {
        // Tabletop: the upper half is only the Amiga picture. Every control
        // moves into the lower pane (tabletopControls), next to the
        // keyboard and joystick, instead of its usual corner.
        let tabletop = state.foldLayout?.posture == .tabletop
        let rail = tabletop ? nil : state.sideRail
        GeometryReader { geo in
            let inset = rail?.edge == .leading ? geo.safeAreaInsets.leading
                                               : geo.safeAreaInsets.trailing
            ZStack {
                if #available(iOS 27.1, *) {
                    FoldObserver()
                }

                content(tabletop: tabletop, rail: rail)
                    // Keep the input overlays off the column when the
                    // overlay window's own safe area does not.
                    .padding(rail?.edgeSet ?? [], max(0, (rail?.width ?? 0) - inset))

                if let rail {
                    railControls(rail,
                                 size: CGSize(width: geo.size.width + inset, height: geo.size.height),
                                 insets: geo.safeAreaInsets)
                        // Out of the safe area, into the column.
                        .padding(rail.edgeSet, -inset)
                        .zIndex(10)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        // Tabletop: iOS puts the key row above the fold and the keys at the
        // bottom; the control strip fits between them and must stay there.
        .ignoresSafeArea(tabletop ? .keyboard : [])
        .tint(.red)
        .onChange(of: state.keyboardOverlayStyle) {
            state.applyPictureInset()
        }
    }

    private func content(tabletop: Bool, rail: SideRail?) -> some View {
        ZStack {
            if !tabletop && rail == nil {
                VStack(alignment: .trailing, spacing: 8) {
                    gearButton(id: "gear")

                    notices

                    if expanded {
                        ControlPanel()
                            .frame(width: 352)
                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
                            .shadow(radius: 8)
                            .interactiveArea("panel")
                    }
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                // Inset from the top-right corner so the gear/close button clears
                // the rounded corner and is comfortably reachable (was flush in
                // the corner, too tight on 11" iPads).
                .padding(.top, 8)
                .padding(.trailing, 16)
                .padding(.bottom, 12)
                // The menu must always draw (and hit-test) above the input
                // overlays — a keyboard covering the open menu makes it unusable.
                .zIndex(10)
            }

            // Must draw and hit-test above the input overlays, same as the
            // menu — a keyboard covering its own toggle would be absurd.
            if let fold = state.foldLayout, fold.posture == .tabletop {
                tabletopControls(fold: fold)
                    .zIndex(10)
            } else if rail == nil {
                QuickControls(faded: faded, wake: wake)
                    .zIndex(9)
                QuickDisk(faded: faded, wake: wake)
                    .padding(.trailing, bookTrailingInset)
                    .zIndex(9)
                QuickDisplay(faded: faded, wake: wake)
                    .zIndex(9)
            }

            if let fold = state.foldLayout {
                FoldInputPane(fold: fold, keyboard: state.showAmigaKeyboard, joystick: state.showJoystick,
                              topReserve: fold.posture == .tabletop
                                  ? tabletopReserve(fold: fold) : 0)
                    .opacity(state.overlayOpacity)
            } else if state.showJoystick {
                VStack {
                    Spacer()
                    VirtualJoystickView()
                }
                .opacity(state.overlayOpacity)
            }

            if state.showAmigaKeyboard && state.foldLayout == nil {
                GeometryReader { geo in
                    VStack {
                        Spacer()
                        // iPhone only: cap the keyboard so the emulator
                        // stays visible. iPad keeps its full-size keys
                        // unconditionally (maxHeight stays .infinity).
                        let kbMax = inputCompact ? geo.size.height * 0.48 : CGFloat.infinity
                        // With the numpad on, it sits to the right of the
                        // keyboard at the same height, as on a real Amiga,
                        // instead of floating over the keys (Vweber73, #10:
                        // on an iPhone in landscape it covered them). Key
                        // width: 15 keyboard units plus 4 numpad keys share
                        // the row, minus padding and gaps.
                        let padUnit = max(1, (geo.size.width - 24 - 16 - 14 * 5 - 6 - 27) / 19)
                        let padRow = (AmigaKeyboardView.outerHeight(maxHeight: kbMax) - 12 - 15) / 4
                        // Too narrow for that (a phone upright): the numpad
                        // sits on top of the keyboard, right-aligned.
                        let beside = padUnit >= 28
                        VStack(alignment: .trailing, spacing: 6) {
                            if state.showNumpad && !beside {
                                NumpadView()
                                    .interactiveArea("numpad")
                            }
                            HStack(alignment: .bottom, spacing: 6) {
                                AmigaKeyboardView(maxHeight: kbMax)
                                    .interactiveArea("keyboard")
                                if state.showNumpad && beside {
                                    NumpadView(keyWidth: padUnit, keyHeight: padRow)
                                        .frame(width: NumpadView.outerWidth(keyWidth: padUnit))
                                        .interactiveArea("numpad")
                                }
                            }
                        }
                            // Report the strip the keyboard occupies so the
                            // core lays the picture out above it instead of
                            // underneath (the r/amiga portrait request).
                            // The measurement may repeat on any layout pass.
                            .background(GeometryReader { kb -> Color in
                                // Raw coverage; applyPictureInset decides
                                // whether it applies (style, fold).
                                let frac = (geo.size.height - kb.frame(in: .global).minY)
                                      / max(geo.size.height, 1)
                                // Its OWN height, not a screen-minus-origin
                                // subtraction: geo is safe-area-inset while
                                // .global is full-screen, and mixing them put
                                // the quick button on top of Esc on iPhone.
                                let h = kb.size.height
                                DispatchQueue.main.async {
                                    // Guard: this block is queued from a
                                    // layout pass, and onDisappear may run
                                    // before it does. Without the check a
                                    // stale inset is restored AFTER the
                                    // keyboard is gone, and the picture
                                    // stays laid out above a keyboard that
                                    // is not there — permanent black band.
                                    guard state.showAmigaKeyboard else { return }
                                    state.keyboardInset = frac
                                    state.applyPictureInset()
                                    let newHeight = max(0, h)
                                    // Publishing an equal value schedules the
                                    // next layout pass and keeps the loop alive.
                                    if abs(state.keyboardHeight - newHeight) > 0.5 {
                                        state.keyboardHeight = newHeight
                                    }
                                }
                                return Color.clear
                            })
                            .padding(.bottom, state.showJoystick
                                     ? (inputCompact ? 140 : 200) : 12)
                            .padding(.horizontal, 12)
                    }
                }
                .opacity(state.overlayOpacity)
                .onDisappear {
                    // The fold input pane sizes its keyboard directly.
                    state.keyboardInset = 0
                    if state.keyboardHeight != 0 {
                        state.keyboardHeight = 0
                    }
                    state.applyPictureInset()
                }
            }

            // Beside the keyboard instead when that is showing (above).
            if state.showNumpad && !tabletop
                && !(state.showAmigaKeyboard && state.foldLayout == nil) {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        NumpadView()
                            .interactiveArea("numpad")
                            .padding(.trailing, 16)
                            .padding(.bottom, state.foldLayout != nil
                                     ? overlayBottomClearance(state) + 48
                                     : (state.showJoystick ? (inputCompact ? 140 : 200)
                                                           : (inputCompact ? 24 : 60)))
                    }
                }
                .padding(.trailing, bookTrailingInset)
                .opacity(state.overlayOpacity)
            }

            if state.showFKeys && !tabletop {
                VStack {
                    HStack {
                        Spacer()
                        FunctionKeyBar(compact: inputCompact || state.foldLayout?.posture == .book)
                            .interactiveArea("fkeys")
                        Spacer()
                    }
                    .padding(.top, 8)
                    Spacer()
                }
                .padding(.trailing, bookTrailingInset)
                .opacity(state.overlayOpacity)
            }
        }
    }
}

private struct FoldInputPane: View {
    let fold: FoldLayout
    let keyboard: Bool
    let joystick: Bool
    /// Tabletop: room kept free at the top of the pane for the controls
    /// OverlayRoot puts there.
    var topReserve: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let safeArea = geo.frame(in: .global)
            let pane = fold.inputPane(in: safeArea)
            let padding: CGFloat = 8
            let spacing: CGFloat = 8
            let stickSize = min(120, max(44, pane.height * 0.25))
            // Tabletop: the device lies on the table and the thumbs come
            // from below, so a stick on the very bottom edge is awkward to
            // reach (Mirco on the Duo, 0.8.1). Lift it clear of the edge.
            let stickLift: CGFloat = joystick && fold.posture == .tabletop
                ? min(64, max(24, pane.height * 0.1)) : 0
            let stickSpace = joystick ? stickSize + spacing + stickLift : 0
            if !pane.isEmpty {
                VStack(spacing: spacing) {
                    if keyboard {
                        AmigaKeyboardView(maxHeight: pane.height - 2 * padding - stickSpace - topReserve,
                                          foldKeySpacing: pane.width < 420 ? 2 : 5)
                            .interactiveArea("keyboard")
                    }
                    if joystick {
                        VirtualJoystickView(paneDiameter: stickSize)
                            .padding(.bottom, stickLift)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, padding)
                .frame(width: pane.width, height: pane.height, alignment: .bottom)
                .offset(x: pane.minX - safeArea.minX, y: pane.minY - safeArea.minY)
            }
        }
    }
}

@available(iOS 27.1, *)
private struct FoldObserver: View {
    @State private var hingeStatus: DeviceHinge.Status?
    #if DEBUG && targetEnvironment(simulator)
    private static let simulatedFoldSetting = ProcessInfo.processInfo.environment["AMIGO_SIMULATED_FOLD"]
    @State private var simulatedPosture = FoldLayout.Posture(rawValue: Self.simulatedFoldSetting ?? "")
    #endif

    var body: some View {
        GeometryReader { geo -> Color in
            let window = geo.frame(in: .global)
            let fold = layout(for: geo, in: window)
            DispatchQueue.main.async {
                OverlayState.shared.setFoldLayout(fold)
            }
            return Color.clear
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .onHingeChange { _, context in
            // Re-read the reserved regions when posture changes at the same
            // window size. Ignore angle updates within the same posture.
            let status = context.hinge?.status
            if hingeStatus != status {
                hingeStatus = status
            }
        }
        #if DEBUG && targetEnvironment(simulator)
        .onReceive(NotificationCenter.default.publisher(for: advanceSimulatedFold)) { _ in
            switch simulatedPosture {
            case nil: simulatedPosture = .tabletop
            case .tabletop: simulatedPosture = .book
            case .book: simulatedPosture = nil
            }
        }
        #endif
    }

    private func layout(for geo: GeometryProxy, in window: CGRect) -> FoldLayout? {
        #if DEBUG && targetEnvironment(simulator)
        // Exercise the same layout and renderer when Device Hub is unavailable.
        if Self.simulatedFoldSetting != nil {
            switch simulatedPosture {
            case .tabletop:
                return FoldLayout(division: CGRect(x: window.minX, y: window.midY - 20,
                                                   width: window.width, height: 40), in: window)
            case .book:
                return FoldLayout(division: CGRect(x: window.midX - 20, y: window.minY,
                                                   width: 40, height: window.height), in: window)
            case nil:
                return nil
            }
        }
        #endif

        guard hingeStatus == nil || hingeStatus == .partiallyOpen else { return nil }
        for region in geo.reservedRegions(kind: .division) {
            let crease = region.frame.offsetBy(dx: window.minX, dy: window.minY)
            if let layout = FoldLayout(division: crease, in: window) {
                return layout
            }
        }
        return nil
    }
}

/// How far up from the bottom a corner control must sit to clear whatever
/// overlay is showing. Shared by both bottom clusters.
///
/// Takes the maximum rather than the first match: the keyboard and the
/// joystick can be up together, and when they are the keyboard sits above
/// the D-pad and is the taller obstacle.
func overlayBottomClearance(_ state: OverlayState) -> CGFloat {
    if let fold = state.foldLayout {
        return fold.posture == .tabletop ? fold.window.maxY - fold.crease.minY + 12 : 16
    }
    var pad: CGFloat = 16
    if state.showJoystick {
        pad = max(pad, inputCompact ? 150 : 190)
    }
    if state.showAmigaKeyboard && state.keyboardHeight > 0 {
        let keyboardBottomInset: CGFloat = state.showJoystick
            ? (inputCompact ? 140 : 200) : 12
        pad = max(pad, state.keyboardHeight + keyboardBottomInset + 12)
    }
    return pad
}

/// Quick controls, bottom-left — the mirror of the gear.
///
/// The gear is for setup; this is for the things you flip mid-session.
/// One tap shows or hides the Amiga keyboard, which is by far the most
/// common thing to want and previously took three taps through the menu
/// (gear → Input & Overlays → Amiga Keyboard). A long press opens the
/// rest of the overlays.
///
/// Placement has to dodge two things it would otherwise sit under: the
/// keyboard covers the bottom strip, and the virtual joystick's D-pad
/// lives in this exact corner. It lifts clear of whichever is showing.
struct QuickControls: View {
    @ObservedObject private var state = OverlayState.shared
    let faded: Bool
    let wake: () -> Void
    var placement = OverlayPlacement.corner
    var idleOpacity = 0.18

    private var bottomPadding: CGFloat { overlayBottomClearance(state) }

    /// iPhone in landscape: above the keyboard there is room for one
    /// button, not a column of four, and the column ran off the top of the
    /// screen (the numpad button with it). The extras go in a row instead.
    @Environment(\.verticalSizeClass) private var vSize
    private var sideways: Bool { vSize == .compact && placement == .corner }

    var body: some View {
        if let rail = placement.rail {
            RailRow(rail: rail) { keyboardButton } extras: {
                if state.quickExpanded { extraButtons }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity,
                   alignment: Alignment(horizontal: rail.horizontal, vertical: .bottom))
        } else if placement == .strip {
            // Tabletop strip: a row, expanding to the right, so nothing
            // grows up across the crease.
            HStack(spacing: 4) {
                keyboardButton
                if state.quickExpanded { extraButtons }
            }
            .animation(.easeOut(duration: 0.2), value: state.showKeyboard)
        } else {
            VStack(alignment: .leading, spacing: 4) {
                Spacer(minLength: 0)

                if state.quickExpanded && !sideways { extraButtons }

                HStack(spacing: 4) {
                    keyboardButton
                    if state.quickExpanded && sideways { extraButtons }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
            .padding(.leading, 16)
            .padding(.bottom, bottomPadding - 2)
            .animation(.easeOut(duration: 0.2), value: state.showKeyboard)
            .animation(.easeOut(duration: 0.2), value: state.showJoystick)
        }
    }

    /// interactiveRects key. The tabletop copy uses its own ids so the
    /// corner copy's onDisappear cannot remove its rects on a posture change.
    private func areaID(_ id: String) -> String { placement.idPrefix + id }

    @ViewBuilder private var extraButtons: some View {
        quickButton("number.square", "Numeric Keypad", on: state.showNumpad, id: areaID("quick-numpad")) {
            state.showNumpad.toggle()
        }
        quickButton("f.cursive", "Function Keys", on: state.showFKeys, id: areaID("quick-fkeys")) {
            state.showFKeys.toggle()
        }
        quickButton("gamecontroller", "Joystick", on: state.showJoystick, id: areaID("quick-joy")) {
            state.showJoystick.toggle()
        }
    }

    // Primary: one tap toggles the keyboard. Long press reveals
    // the rest rather than adding a second permanent button.
    private var keyboardButton: some View {
        HoldButton {
            state.showKeyboard.toggle()
            wake()
        } hold: {
            withAnimation(.easeOut(duration: 0.15)) { state.quickExpanded.toggle() }
            wake()
        } label: {
            OverlayCircle(icon: state.showKeyboard ? "keyboard.chevron.compact.down" : "keyboard",
                          on: state.showKeyboard)
        }
        .accessibilityLabel(state.showKeyboard ? "Hide Keyboard" : "Show Keyboard")
        .accessibilityAction(named: "More Input Controls") { state.quickExpanded.toggle() }
        .opacity(state.showKeyboard || state.quickExpanded ? 1.0 : (faded ? idleOpacity : 0.85))
        .interactiveArea(areaID("quick-keyboard"))
    }

    /// The edge the extras slide in from in the side column.
    private var railEdge: Edge? {
        placement.rail.map { $0.edge == .trailing ? .trailing : .leading }
    }

    private func quickButton(_ icon: String, _ label: String, on: Bool, id: String,
                             action: @escaping () -> Void) -> some View {
        Button {
            action()
            wake()
        } label: {
            OverlayCircle(icon: icon, on: on, small: true)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(on ? .isSelected : [])
        .interactiveArea(id)
        .transition(.opacity.combined(with: .move(edge: railEdge ?? (placement == .strip || sideways ? .leading : .bottom))))
    }
}

/// Display settings, top-left — the fourth corner.
///
/// The gear (top-right) is for setup, the quick controls (bottom-left)
/// for input, the disk (bottom-right) for media. Display was the one
/// thing you still had to open the menu for, and it is the one people
/// fiddle with while looking at the picture — which is precisely when a
/// modal menu covering that picture is useless.
///
/// One tap flips Picture between Fit and Fill; that is the lever for
/// "why is there so much black", which on a phone in portrait is a
/// question the geometry guarantees somebody asks. Long press reveals
/// the rest, matching the quick-controls idiom rather than inventing a
/// second one.
///
/// Expands downward, since it hangs from the top edge. TV Out stays in
/// the menu deliberately — it is a connect-time decision, not something
/// flipped mid-session.
struct QuickDisplay: View {
    @ObservedObject private var state = OverlayState.shared
    let faded: Bool
    let wake: () -> Void
    var placement = OverlayPlacement.corner
    var idleOpacity = 0.18

    var body: some View {
        if let rail = placement.rail {
            RailRow(rail: rail) { fitButton } extras: {
                if state.quickDisplayExpanded { extraButtons }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity,
                   alignment: Alignment(horizontal: rail.horizontal, vertical: .top))
            .animation(Self.zoomAnimation, value: state.pictureMode)
        } else if placement == .strip {
            // Tabletop strip: a row, expanding to the right.
            HStack(spacing: 4) {
                fitButton
                if state.quickDisplayExpanded { extraButtons }
            }
            .animation(Self.zoomAnimation, value: state.pictureMode)
        } else {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    fitButton
                    if state.quickDisplayExpanded && sideways { extraButtons }
                }

                if state.quickDisplayExpanded && !sideways { extraButtons }

                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(.top, 8)
            .padding(.leading, 16)
            .animation(.easeOut(duration: 0.2), value: state.quickDisplayExpanded)
            .animation(Self.zoomAnimation, value: state.pictureMode)
        }
    }

    /// See QuickControls.areaID.
    private func areaID(_ id: String) -> String { placement.idPrefix + id }

    /// See QuickControls.sideways: the column would run into the keyboard
    /// button below it.
    @Environment(\.verticalSizeClass) private var vSize
    private var sideways: Bool { vSize == .compact && placement == .corner }

    /// Same length and curve as animate_picture_zoom in video_sdl.cpp.
    private static let zoomAnimation = Animation.timingCurve(0.215, 0.61, 0.355, 1, duration: 0.25)

    private var fitButton: some View {
        HoldButton {
            state.togglePictureZoom()
            wake()
        } hold: {
            withAnimation(.easeOut(duration: 0.15)) { state.quickDisplayExpanded.toggle() }
            wake()
        } label: {
            // The arrows show what a tap does, as in a video player.
            OverlayCircle(icon: state.pictureMode == .fit ? "arrow.up.left.and.arrow.down.right"
                                                          : "arrow.down.right.and.arrow.up.left",
                          on: state.pictureMode == .fill)
        }
        .accessibilityLabel(state.pictureMode == .fit ? "Fill Screen" : "Fit Picture")
        .accessibilityAction(named: "More Display Controls") { state.quickDisplayExpanded.toggle() }
        .opacity(state.quickDisplayExpanded ? 1.0 : (faded ? idleOpacity : 0.85))
        .interactiveArea(areaID("quick-display"))
    }

    @ViewBuilder private var extraButtons: some View {
        quickButton(state.fullscreenDisplay ? "rectangle.inset.filled" : "rectangle", "Use Full Screen",
                    on: state.fullscreenDisplay, id: areaID("quick-fullscreen")) {
            state.fullscreenDisplay.toggle()
            UserDefaults.standard.set(state.fullscreenDisplay, forKey: "fullscreenDisplay")
            ipaduae_set_safe_area(state.fullscreenDisplay ? 0 : 1)
        }
        quickButton(state.crtLevel > 0 ? "tv.fill" : "tv", "CRT Scanlines",
                    on: state.crtLevel > 0, id: areaID("quick-crt")) {
            // Same 4-step cycle as the menu row; crtLevel's didSet
            // persists and pushes to the core.
            state.crtLevel = (state.crtLevel + 1) % 4
        }
        quickButton(state.showLEDs ? "circle.grid.2x1.fill" : "circle.grid.2x1", "Status LEDs",
                    on: state.showLEDs, id: areaID("quick-leds")) {
            state.showLEDs.toggle()
            UserDefaults.standard.set(state.showLEDs, forKey: "showLEDs")
            ipaduae_set_leds(state.showLEDs ? 1 : 0)
            ConfigStore.set("show_leds", state.showLEDs ? "true" : "false")
        }
    }

    /// The edge the extras slide in from in the side column.
    private var railEdge: Edge? {
        placement.rail.map { $0.edge == .trailing ? .trailing : .leading }
    }

    private func quickButton(_ icon: String, _ label: String, on: Bool, id: String,
                             action: @escaping () -> Void) -> some View {
        Button {
            action()
            wake()
        } label: {
            OverlayCircle(icon: icon, on: on, small: true)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(on ? .isSelected : [])
        .interactiveArea(id)
        .transition(.opacity.combined(with: .move(edge: railEdge ?? (placement == .strip || sideways ? .leading : .top))))
    }
}

/// Disk access, bottom-right — swap media without opening the menu.
///
/// Inserting a disk is the single most common thing anyone does with an
/// emulator, and it was buried behind gear → Insert DF0… → pick. Eight
/// menu rows existed purely for insert/eject across four drives; this
/// replaces all of them.
///
/// Sits opposite the quick controls and clears the same obstacles — note
/// the joystick's FIRE button lives in this corner, not just the D-pad.
struct QuickDisk: View {
    @ObservedObject private var state = OverlayState.shared
    let faded: Bool
    let wake: () -> Void
    /// Tabletop: set by OverlayRoot to the room below the strip; the
    /// button then lays out inline and the panel opens downward.
    var inlinePanelHeight: CGFloat? = nil
    var placement = OverlayPlacement.corner
    var idleOpacity = 0.18
    /// Side column: the most height the panel may take.
    var railPanelHeight: CGFloat = .infinity
    /// Side column: room to leave below the button.
    var railBottom: CGFloat = 8

    @State private var drive = 0
    @State private var showingCDs = false
    @State private var refresh = 0

    private var floppyDir: URL { ConfigStore.floppiesDir }

    private var images: [URL] {
        showingCDs
            ? ConfigStore.mediaFiles(in: ConfigStore.cdsDir,
                                     extensions: ["cue", "ccd", "mds", "nrg", "iso", "chd"])
            : ConfigStore.mediaFiles(in: floppyDir,
                                     extensions: ["adf", "adz", "dms", "ipf", "zip", "gz",
                                                  "lha", "lzh", "lzx", "7z"])
    }

    /// What the selected drive currently holds — read from the CORE, not
    /// the config. Inserting goes through disk_insert() and never writes
    /// the config, so the config says "empty" no matter what is in the
    /// drive.
    private var mounted: String? {
        if showingCDs { return ConfigStore.currentCD }
        guard let c = ipaduae_floppy_name(Int32(drive)) else { return nil }
        return String(cString: c)
    }

    var body: some View {
        if let rail = placement.rail {
            let corner = Alignment(horizontal: rail.horizontal, vertical: .bottom)
            ZStack(alignment: corner) {
                diskButton
                    .railColumn(rail)
                    .padding(.bottom, railBottom)
                if state.diskExpanded {
                    panel
                        .frame(width: 300)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
                        .shadow(radius: 8)
                        .interactiveArea("rail-disk-panel")
                        .frame(maxHeight: railPanelHeight, alignment: .bottom)
                        .padding(.bottom, 8)
                        .padding(rail.edgeSet, rail.width + 4)
                        .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: corner)
        } else if let panelHeight = inlinePanelHeight {
            // Tabletop: the button sits in the lower pane's strip and the
            // panel opens downward, over the keyboard, never up across the
            // crease. Its list is the flexible part and shrinks to fit.
            VStack(alignment: .trailing, spacing: 8) {
                diskButton
                if state.diskExpanded {
                    panel
                        .frame(width: 300)
                        .frame(maxHeight: panelHeight)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
                        .shadow(radius: 8)
                        .interactiveArea("tt-disk-panel")
                        .transition(.opacity.combined(with: .move(edge: .top)))
                }
            }
        } else {
            VStack(alignment: .trailing, spacing: 8) {
                Spacer(minLength: 0)

                if state.diskExpanded {
                    panel
                        .frame(width: 300)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
                        .shadow(radius: 8)
                        .interactiveArea("disk-panel")
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                }

                diskButton
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
            .padding(.trailing, 16)
            .padding(.bottom, overlayBottomClearance(state) - 2)
            .animation(.easeOut(duration: 0.2), value: state.showKeyboard)
            .animation(.easeOut(duration: 0.2), value: state.showJoystick)
        }
    }

    private var diskButton: some View {
        Button {
            withAnimation(.easeOut(duration: 0.15)) { state.diskExpanded.toggle() }
            refresh += 1
            wake()
        } label: {
            OverlayCircle(icon: state.diskExpanded ? "xmark" : "opticaldiscdrive",
                          on: state.diskExpanded)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(state.diskExpanded ? "Close Disks" : "Disks")
        .opacity(state.diskExpanded ? 1.0 : (faded ? idleOpacity : 0.85))
        .interactiveArea(inlinePanelHeight == nil ? placement.idPrefix + "disk-button" : "tt-disk-button")
    }

    private var panel: some View {
        VStack(alignment: .leading, spacing: 6) {
            Picker("", selection: $showingCDs) {
                Text("Floppies").tag(false)
                Text("CDs").tag(true)
            }
            .pickerStyle(.segmented)

            // Drive selector only when there is a choice to make.
            if !showingCDs && state.floppyDrives > 1 {
                Picker("", selection: $drive) {
                    ForEach(0..<state.floppyDrives, id: \.self) { d in
                        Text("DF\(d)").tag(d)
                    }
                }
                .pickerStyle(.segmented)
            }

            // Floppy speed lives here, not in the Machine panel. Among CPU
            // and RAM settings "speed" reads as machine speed; next to the
            // disks it can only mean one thing.
            if !showingCDs {
                Picker("", selection: Binding(
                    get: { state.floppySpeed },
                    set: { state.applyFloppySpeed($0) })) {
                    Text("1×").tag(100)
                    Text("2×").tag(200)
                    Text("4×").tag(400)
                    Text("8×").tag(800)
                    Text("Turbo").tag(0)
                }
                .pickerStyle(.segmented)
                Text(state.floppySpeed == 100
                     ? "Drive speed: real hardware timing."
                     : (state.floppySpeed == 0
                        ? "Drive speed: turbo — loads complete instantly. Copy-protected disks fall back to real speed on their own."
                        : "Drive speed: faster loading. Sound and picture are unaffected."))
                    .font(.caption2).foregroundStyle(Color.note)
            }

            if let mounted {
                MenuRow(icon: "eject", title: "Eject — \(URL(fileURLWithPath: mounted).lastPathComponent)") {
                    if showingCDs {
                        ConfigStore.ejectCD()
                    } else {
                        ipaduae_eject_floppy(Int32(drive))
                    }
                    // disk_eject is queued into the emulator; re-read a
                    // moment later so the row reflects reality.
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { refresh += 1 }
                }
            }

            if images.isEmpty {
                Text(showingCDs
                     ? "No CD images. Drop .cue/.iso/.chd into Files › Amigo › CDs, or drag one onto the screen."
                     : "No disk images. Drop .adf files into Files › Amigo › Floppies, or drag one onto the screen.")
                    .font(.caption).foregroundStyle(Color.note)
                    .padding(.vertical, 6)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(images, id: \.self) { url in
                        let isIn = mounted.map { $0 == url.path } ?? false
                        MenuRow(icon: isIn ? "checkmark.circle.fill"
                                           : (showingCDs ? "opticaldisc" : "opticaldiscdrive"),
                                title: ConfigStore.relativeName(
                                    url, in: showingCDs ? ConfigStore.cdsDir : floppyDir),
                                active: isIn ? true : nil) {
                            if showingCDs {
                                ConfigStore.mountCD(url: url)
                            } else {
                                NSLog("iPadUAE quickdisk: insert DF%d %@", drive, url.path)
                                ipaduae_insert_floppy(Int32(drive), url.path)
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { refresh += 1 }
                            }
                            withAnimation { state.diskExpanded = false }
                        }
                    }
                }
            }
            .frame(maxHeight: 260)

            if showingCDs {
                Text("Inserting a CD restarts the Amiga.")
                    .font(.caption2).foregroundStyle(Color.note)
            } else {
                // The insert-disk hand coming back is where new users give
                // up and write the review; the answer is one tap from here.
                MenuRow(icon: "stethoscope", title: "Disk not booting? Check setup…") {
                    withAnimation { state.diskExpanded = false }
                    BootCheckPresenter.shared.present()
                }
            }
        }
        .padding(10)
        .id(refresh)
    }
}

/// "Speed: …" in the main menu. Says so when Low Power Mode is holding
/// the CPU at Original, so a slower Amiga is never a mystery.
private struct SpeedRow: View {
    let action: () -> Void
    @ObservedObject private var lowPower = LowPowerSpeed.shared

    var body: some View {
        let configured = ConfigStore.currentSpeed
        MenuRow(icon: lowPower.holding ? "leaf" : "gauge.with.dots.needle.67percent",
                title: lowPower.holding
                    ? "Speed: Original (Low Power Mode)"
                    : "Speed: \(configured.label)",
                action: action)
    }
}

struct ControlPanel: View {
    enum Submenu { case none, df0, df1, df2, df3, kickstart, harddrive, cdrom, machine, controller, configs, states, cloud, clipboard, display, inputs, help, about }
    @State private var submenu: Submenu = .none
    @ObservedObject private var state = OverlayState.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            switch submenu {
            // The main menu outgrew small screens (11" landscape: the panel
            // ran off the bottom and pushed the close button into the status
            // bar). Render it plain when it fits, scrollable when it doesn't.
            case .none:
                ViewThatFits(in: .vertical) {
                    mainMenu
                    ScrollView { mainMenu }
                }
            case .df0: FloppyPicker(drive: 0) { submenu = .none }
            case .df1: FloppyPicker(drive: 1) { submenu = .none }
            case .df2: FloppyPicker(drive: 2) { submenu = .none }
            case .df3: FloppyPicker(drive: 3) { submenu = .none }
            case .kickstart: KickstartPicker { submenu = .none }
            case .harddrive: HardDrivePicker { submenu = .none }
            case .cdrom: CDPicker { submenu = .none }
            case .machine: MachinePanel { submenu = .none }
            case .controller: ControllerPanel { submenu = .none }
            case .configs: ConfigurationsPanel { submenu = .none }
            case .states: StatePanel { submenu = .none }
            case .cloud: CloudPanel { submenu = .none }
            case .clipboard: ClipboardPanel { submenu = .none }
            case .display: DisplayPanel { submenu = .none }
            case .inputs: InputPanel { submenu = .none }
            case .help: HelpPanel { submenu = .none }
            case .about: AboutPanel { submenu = .none }
            }
        }
        .padding(12)
    }

    private var mainMenu: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Amigo").font(.headline).padding(.bottom, 6)
            // Inserting and ejecting moved to the disk button, bottom-right
            // — eight rows for four drives, replaced by the thing people
            // actually reach for mid-game.
            // Drive count is a property of the machine, so it is set in
            // the Machine panel; multi-disk games are the reason anyone
            // wants more than two.
            MenuRow(icon: "tray.and.arrow.down", title: "Import Files (disks, ROMs, HDFs)…") {
                MediaPickerPresenter.shared.present()
            }
            Divider().padding(.vertical, 4)
            MenuRow(icon: "memorychip", title: "Kickstart ROM…") { submenu = .kickstart }
            MenuRow(icon: "internaldrive", title: "Hard Drives…") { submenu = .harddrive }
            MenuRow(icon: "opticaldisc", title: "CD-ROM & CD32 Console…") { submenu = .cdrom }
            MenuRow(icon: "cpu", title: "Machine (CPU / RAM / RTG / Net)…") { submenu = .machine }
            SpeedRow { submenu = .machine }
            // "Controller (CD32 pad)…" read as CD32-only: users asking for
            // gamepad support scanned right past it. CD32 mode lives inside
            // the panel; the row says what people are looking for.
            MenuRow(icon: "gamecontroller", title: "Game Controller (Bluetooth/USB)…") { submenu = .controller }
            MenuRow(icon: "square.stack.3d.up", title: "Configurations (save/load setups)…") { submenu = .configs }
            MenuRow(icon: "clock.arrow.circlepath", title: "Save States…") { submenu = .states }
            MenuRow(icon: "icloud", title: "iCloud Sync…") { submenu = .cloud }
            MenuRow(icon: "doc.on.clipboard", title: "Clipboard (copy/paste with iOS)…") { submenu = .clipboard }
            Divider().padding(.vertical, 4)
            MenuRow(icon: "display", title: "Display (picture, CRT, TV out)…") { submenu = .display }
            MenuRow(icon: "hand.tap", title: "Input & Overlays (keyboard, joystick)…") { submenu = .inputs }
            Divider().padding(.vertical, 4)
            MenuRow(icon: "arrow.counterclockwise", title: "Reset",
                    detail: "Restarts the Amiga, like Ctrl-Amiga-Amiga. Unsaved work is lost.") { ipaduae_reset(0) }
            MenuRow(icon: "exclamationmark.arrow.circlepath", title: "Hard Reset",
                    detail: "Like switching it off and on: also clears the RAM disk and anything that survives a reset.") { ipaduae_reset(1) }
            Divider().padding(.vertical, 4)
            MenuRow(icon: "questionmark.circle", title: "Controls & Help…") { submenu = .help }
            MenuRow(icon: "info.circle", title: "About & Licenses…") { submenu = .about }
            Text("Add disks & Kickstart ROMs via Files:\nOn My \(inputCompact ? "iPhone" : "iPad") › Amigo")
                .font(.footnote)
                .foregroundStyle(Color.note)
        }
    }
}

/// Everything that changes how the picture looks. Split out of the main
/// menu, which had grown to 36 rows.
struct DisplayPanel: View {
    let onDone: () -> Void
    @ObservedObject private var state = OverlayState.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Button(action: onDone) { Label("Back", systemImage: "chevron.left") }
                    .buttonStyle(.plain)
                Spacer()
                Text("Display").font(.headline)
            }
            .padding(.bottom, 6)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    MenuRow(icon: state.crtLevel > 0 ? "tv.fill" : "tv",
                            title: {
                                switch state.crtLevel {
                                case 1: return "CRT Scanlines: Light"
                                case 2: return "CRT Scanlines: Medium"
                                case 3: return "CRT Scanlines: Heavy"
                                default: return "CRT Scanlines: Off"
                                }
                            }(),
                            active: state.crtLevel > 0,
                            detail: "Darkens every other line like an old tube monitor. Tap to step through Light, Medium and Heavy.") {
                        state.crtLevel = (state.crtLevel + 1) % 4
                    }
                    MenuRow(icon: "speedometer",
                            title: state.vsync ? "Display Sync: On (smooth)" : "Display Sync: Off (fast)",
                            active: state.vsync,
                            detail: "Paces the Amiga to the screen: smoother scrolling and a cooler device. Off lets a Maximum-speed CPU run flat out.") {
                        state.setVsync(!state.vsync)
                    }
                    MenuRow(icon: state.showLEDs ? "circle.grid.2x1.fill" : "circle.grid.2x1",
                            title: state.showLEDs ? "Hide LED Bar" : "Show LED Bar",
                            active: state.showLEDs,
                            detail: "The strip under the picture: power, disk and CD activity, speed and frame rate.") {
                        state.showLEDs.toggle()
                        UserDefaults.standard.set(state.showLEDs, forKey: "showLEDs")
                        ipaduae_set_leds(state.showLEDs ? 1 : 0)
                        ConfigStore.set("show_leds", state.showLEDs ? "true" : "false")
                    }
                    MenuRow(icon: state.showStatusBar ? "clock.fill" : "clock",
                            title: state.showStatusBar ? "Show Status Bar: On" : "Show Status Bar: Off",
                            active: state.showStatusBar,
                            detail: "The iOS clock and battery. On the iPhone Duo they sit in the side column and take no room from the picture.") {
                        state.showStatusBar.toggle()
                    }
                    MenuRow(icon: state.fullscreenDisplay ? "rectangle.inset.filled" : "rectangle",
                            title: state.fullscreenDisplay ? "Display: Fullscreen (corners may crop)" : "Display: Safe Area",
                            active: state.fullscreenDisplay,
                            detail: "Safe Area keeps the picture clear of rounded corners and the camera. Fullscreen uses every pixel.") {
                        state.fullscreenDisplay.toggle()
                        UserDefaults.standard.set(state.fullscreenDisplay, forKey: "fullscreenDisplay")
                        ipaduae_set_safe_area(state.fullscreenDisplay ? 0 : 1)
                    }
                    MenuRow(icon: state.pictureMode == .fit ? "aspectratio" : "aspectratio.fill",
                            title: state.pictureMode == .fit ? "Picture: Fit (whole picture)"
                                : state.pictureMode == .fill ? "Picture: Fill (crops the edges)"
                                : "Picture: Stretch (distorts)",
                            active: state.pictureMode != .stretch,
                            detail: "Fit shows everything and may leave black bars. Fill covers the screen and cuts off what does not fit. Stretch covers it by distorting. The button on the screen switches between Fit and Fill.") {
                        switch state.pictureMode {
                        case .fit: state.setPictureMode(.fill)
                        case .fill: state.setPictureMode(.stretch)
                        case .stretch: state.setPictureMode(.fit)
                        }
                    }
                    MenuRow(icon: "tv", title: state.externalDisplay ? "TV Out: On (when connected)" : "TV Out: Off",
                            active: state.externalDisplay,
                            detail: "Shows the Amiga on a TV or monitor connected by cable or AirPlay.") {
                        state.externalDisplay.toggle()
                        UserDefaults.standard.set(state.externalDisplay, forKey: "externalDisplay")
                        ipaduae_set_external_display(state.externalDisplay ? 1 : 0)
                    }
                }
            }
            .frame(maxHeight: 460)
        }
    }
}

/// Keyboard, joystick and the on-screen overlays.
struct InputPanel: View {
    let onDone: () -> Void
    @ObservedObject private var state = OverlayState.shared
    /// Polled while the panel is open: mousehack goes live a moment after
    /// the first touch, so a single read at render time would mislead.
    @State private var mousehackLive = ipaduae_mousehack_alive() != 0
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Button(action: onDone) { Label("Back", systemImage: "chevron.left") }
                    .buttonStyle(.plain)
                Spacer()
                Text("Input & Overlays").font(.headline)
            }
            .padding(.bottom, 6)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if FloppyHaptics.supported {
                        MenuRow(icon: state.floppyHaptics ? "waveform" : "waveform.slash",
                                title: state.floppyHaptics ? "Floppy Haptics: On" : "Floppy Haptics: Off",
                                active: state.floppyHaptics,
                            detail: "A light tick in your hand with every step of the disk drive.") {
                            state.floppyHaptics.toggle()
                        }
                    }
                    MenuRow(icon: state.autoFireRate > 0 ? "bolt.horizontal.fill" : "bolt.horizontal",
                            title: state.autoFireRate == 0
                                ? "Auto-Fire: Off (hold to fire)"
                                : "Auto-Fire: \(state.autoFireRate)/sec",
                            active: state.autoFireRate > 0,
                            detail: "Holding the on-screen FIRE button shoots repeatedly. Tap to choose 6, 10 or 15 shots a second.") {
                        // Off → 6 → 10 → 15 → off. 6 is comfortable for
                        // shooters, 15 is about as fast as an Amiga game
                        // will register.
                        switch state.autoFireRate {
                        case 0:  state.autoFireRate = 6
                        case 6:  state.autoFireRate = 10
                        case 10: state.autoFireRate = 15
                        default: state.autoFireRate = 0
                        }
                    }
                    MenuRow(icon: state.tabletMode ? "hand.point.up.left.fill" : "hand.point.up.left",
                            title: state.tabletMode
                                ? (mousehackLive ? "1:1 Mouse: On" : "1:1 Mouse: On — not active")
                                : "1:1 Mouse: Off (relative/trackpad)",
                            active: state.tabletMode) {
                        state.tabletMode.toggle()
                        ConfigStore.setTabletMode(state.tabletMode)
                    }
                    // 1:1 needs the guest mousehack driver (Kickstart
                    // 2.0+). On 1.3 the core silently falls back to
                    // relative drag-and-hold while this row still said
                    // "On" — reported from EAB as "1:1 touch doesn't
                    // seem to work".
                    if state.tabletMode {
                        Text(mousehackLive
                             ? "Active — the pointer follows your finger exactly."
                             : "Not active yet. 1:1 needs Kickstart 2.0 or newer; on Kickstart 1.3 touch falls back to drag-and-hold, which still draws and moves icons. On a capable ROM it turns active as soon as you touch the screen.")
                            .font(.caption)
                            .foregroundStyle(mousehackLive ? AnyShapeStyle(Color.note)
                                                           : AnyShapeStyle(.orange))
                            .padding(.horizontal, 4)
                            .padding(.bottom, 4)
                            .onReceive(tick) { _ in
                                mousehackLive = ipaduae_mousehack_alive() != 0
                            }
                    }
                    if !state.tabletMode {
                        Text("Off — slide anywhere to nudge the pointer, like a trackpad. On, the pointer jumps to your finger.")
                            .font(.caption)
                            .foregroundStyle(Color.note)
                            .padding(.horizontal, 4)
                            .padding(.bottom, 4)
                    }
                    MenuRow(icon: state.penPressure ? "pencil.tip.crop.circle.fill" : "pencil.tip.crop.circle",
                            title: state.penPressure
                                ? "Pencil Pressure: On"
                                : "Pencil Pressure: Off",
                            active: state.penPressure) {
                        state.penPressure.toggle()
                        ConfigStore.setPenPressure(state.penPressure)
                    }
                    // The library the Amiga side opens is installed by the
                    // boot ROM at reset, so this cannot be a live toggle
                    // like 1:1 Mouse above it.
                    Text(state.penPressure
                         ? "On. Deluxe Paint and other programs that read tablet pressure follow the Pencil's tip force. Restart the Amiga to apply."
                         : "Off — paint programs see a plain mouse. Switch on for Pencil pressure in Deluxe Paint and the like, then restart the Amiga.")
                        .font(.caption)
                        .foregroundStyle(Color.note)
                        .padding(.horizontal, 4)
                        .padding(.bottom, 4)
                    MenuRow(icon: state.serialTablet ? "cable.connector.horizontal" : "cable.connector",
                            title: state.serialTablet
                                ? "Serial Tablet: On (Wacom)"
                                : "Serial Tablet: Off",
                            active: state.serialTablet) {
                        state.serialTablet.toggle()
                        ConfigStore.setSerialTablet(state.serialTablet)
                    }
                    Text(state.serialTablet
                         ? "On. The Pencil is a Wacom tablet on the serial port. In TVPaint set the tablet Type to \"Wacom A4+ Pressure\". Restart the Amiga to apply."
                         : "Off — the serial port is empty. Switch on for TVPaint and other programs that drive a tablet themselves, then restart the Amiga.")
                        .font(.caption)
                        .foregroundStyle(Color.note)
                        .padding(.horizontal, 4)
                        .padding(.bottom, 4)
                    MenuRow(icon: "keyboard", title: state.showKeyboard ? "Hide Keyboard" : "Show Keyboard",
                            active: state.showKeyboard,
                            detail: "Same as the keyboard button on the screen.") {
                        state.showKeyboard.toggle()
                    }
                    MenuRow(icon: state.systemKeyboard ? "keyboard.badge.ellipsis" : "keyboard.macwindow",
                            title: state.systemKeyboard ? "Keyboard: Apple" : "Keyboard: Amiga",
                            active: state.systemKeyboard,
                            detail: state.systemKeyboard
                                ? "The standard iOS keyboard, with Esc, Ctrl, Amiga, cursor and F-keys in a row above it. Good for typing. Games that need a key held down work better with the Amiga keyboard."
                                : "All keys of a real Amiga keyboard; keys can be held down. Tap to use the standard Apple keyboard instead.") {
                        state.systemKeyboard.toggle()
                    }
                    if !state.systemKeyboard {
                    MenuRow(icon: state.keyboardOverlayStyle ? "square.on.square" : "rectangle.bottomthird.inset.filled",
                            title: state.keyboardOverlayStyle ? "Keyboard Style: Overlay (see-through)"
                                                              : "Keyboard Style: Screen above",
                            active: !state.keyboardOverlayStyle,
                            detail: "Overlay lays the keyboard over the picture. Screen above moves the picture up so nothing is covered.") {
                        state.keyboardOverlayStyle.toggle()
                        UserDefaults.standard.set(state.keyboardOverlayStyle, forKey: "keyboardOverlayStyle")
                    }
                    }
                    MenuRow(icon: "f.cursive", title: state.showFKeys ? "Hide Function Keys" : "Function Keys (F1–F10)",
                            active: state.showFKeys,
                            detail: "A row of F1–F10 at the top of the screen, for hardware keyboards without them.") {
                        state.showFKeys.toggle()
                    }
                    MenuRow(icon: "number.square", title: state.showNumpad ? "Hide Numpad" : "Numpad (WHDLoad quit keys)",
                            active: state.showNumpad,
                            detail: "The Amiga's number pad. Many WHDLoad games quit with a key on it.") {
                        state.showNumpad.toggle()
                    }
                    MenuRow(icon: "gamecontroller", title: state.showJoystick ? "Hide Joystick" : "Virtual Joystick",
                            active: state.showJoystick,
                            detail: "Stick and FIRE button on the screen. While shown, the cursor keys steer the joystick instead of typing.") {
                        state.showJoystick.toggle()
                    }
                    // Overlay transparency: applies to keyboard/numpad/F-keys/joystick.
                    HStack(spacing: 10) {
                        Image(systemName: "circle.lefthalf.filled").frame(width: 22)
                        Slider(value: Binding(
                            get: { state.overlayOpacity },
                            set: {
                                state.overlayOpacity = $0
                                UserDefaults.standard.set($0, forKey: "overlayOpacity")
                            }), in: 0.25...1.0)
                        Text("\(Int(state.overlayOpacity * 100)) %")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(Color.note)
                            .frame(width: 44, alignment: .trailing)
                    }
                    .padding(.top, 4)
                    .padding(.horizontal, 4)
                    Text("How see-through the on-screen keyboard, keypad and joystick are.")
                        .font(.caption)
                        .foregroundStyle(Color.note)
                        .padding(.horizontal, 4)
                        .padding(.bottom, 4)
                }
            }
            .frame(maxHeight: 460)
        }
    }
}

extension Color {
    /// Captions and explanations in the panels. Not `.secondary`: on iOS 27
    /// that style is not drawn at all inside a ScrollView on the panels'
    /// material, so every note and caption there was blank. A plain colour
    /// is drawn, and passes the contrast audit.
    static let note = Color(uiColor: UIColor {
        $0.userInterfaceStyle == .dark ? UIColor(white: 1, alpha: 0.75) : UIColor(white: 0, alpha: 0.72)
    })
}

struct MenuRow: View {
    let icon: String
    let title: String
    /// nil = plain action row; true/false = a toggle showing its state.
    var active: Bool? = nil
    /// What the setting does, in a sentence under the title.
    var detail: String? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .frame(width: 22)
                    .foregroundStyle(active == true ? AnyShapeStyle(.red) : AnyShapeStyle(.primary))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                    if let detail {
                        Text(detail)
                            .font(.caption)
                            .foregroundStyle(Color.note)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 4)
                if let active {
                    Image(systemName: active ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(active ? AnyShapeStyle(.red) : AnyShapeStyle(Color.note.opacity(0.6)))
                }
            }
            .contentShape(Rectangle())
            .padding(.vertical, 8)
            .padding(.horizontal, 4)
        }
        .buttonStyle(.plain)
    }
}

struct KickstartPicker: View {
    let onDone: () -> Void
    private var roms: [URL] {
        ConfigStore.mediaFiles(in: ConfigStore.kickstartsDir,
                               extensions: ["rom", "bin", "zip", "lha", "7z",
                                            "a500", "a600", "a1200", "a4000"])
    }
    private var current: String { ConfigStore.currentValue("kickstart_rom_file") ?? ":AROS" }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Button(action: onDone) { Label("Back", systemImage: "chevron.left") }
                    .buttonStyle(.plain)
                Spacer()
                Text("Kickstart").font(.headline)
            }
            .padding(.bottom, 6)
            Text("Changing the ROM restarts the Amiga.")
                .font(.footnote).foregroundStyle(Color.note).padding(.bottom, 4)

            MenuRow(icon: current == ":AROS" ? "checkmark.circle.fill" : "circle",
                    title: "Built-in AROS ROM") {
                ConfigStore.selectBuiltInAROS()
                onDone()
            }
            if roms.isEmpty {
                Text("No ROM files found.\nDrop Kickstart images into Files › Amigo › Kickstarts, or use Import Files… in the gear menu.")
                    .font(.footnote).foregroundStyle(Color.note).padding(.vertical, 8)
            } else if current == ":AROS" {
                // The single most common onboarding failure: the ROM is
                // imported, listed here, and never tapped. Say it where it
                // is about to happen.
                Text("Your ROM is imported but AROS is still selected — tap the ROM below to use it. Most original floppy games need a real Kickstart.")
                    .font(.footnote).foregroundStyle(Color.note).padding(.vertical, 4)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(roms, id: \.self) { url in
                        MenuRow(icon: current == url.path ? "checkmark.circle.fill" : "memorychip",
                                title: ConfigStore.relativeName(url, in: ConfigStore.kickstartsDir)) {
                            ConfigStore.selectKickstart(path: url.path)
                            onDone()
                        }
                    }
                }
            }
            .frame(maxHeight: 420)
            if !roms.isEmpty {
                Text("After choosing a ROM, pick a matching Machine preset: A500 for most floppy games, A1200 for AGA titles and WHDLoad. Amiga Forever ROMs need their rom.key file in the same folder.")
                    .font(.caption2).foregroundStyle(Color.note).padding(.top, 6)
            }
        }
    }
}

/// Game-controller routing. Persisted in UserDefaults and re-applied to
/// the core at overlay install and on every change; the core itself
/// re-applies on controller connect/disconnect.
struct ControllerPanel: View {
    let onDone: () -> Void
    @State private var port = UserDefaults.standard.object(forKey: "controllerPort") as? Int ?? 1
    @State private var cd32 = UserDefaults.standard.bool(forKey: "controllerCD32")
    @State private var autofire = UserDefaults.standard.bool(forKey: "controllerAutofire")

    static func applyStored() {
        let port = UserDefaults.standard.object(forKey: "controllerPort") as? Int ?? 1
        ipaduae_set_controller(Int32(port),
                               UserDefaults.standard.bool(forKey: "controllerCD32") ? 1 : 0,
                               UserDefaults.standard.bool(forKey: "controllerAutofire") ? 1 : 0)
    }

    private func apply() {
        UserDefaults.standard.set(port, forKey: "controllerPort")
        UserDefaults.standard.set(cd32, forKey: "controllerCD32")
        UserDefaults.standard.set(autofire, forKey: "controllerAutofire")
        ipaduae_set_controller(Int32(port), cd32 ? 1 : 0, autofire ? 1 : 0)
    }

    private var connectedName: String? {
        ipaduae_controller_name().map { String(cString: $0) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Button(action: onDone) { Label("Back", systemImage: "chevron.left") }
                    .buttonStyle(.plain)
                Spacer()
                Text("Game Controller").font(.headline)
            }
            .padding(.bottom, 6)

            if let name = connectedName {
                Label(name, systemImage: "gamecontroller.fill")
                    .font(.footnote).foregroundStyle(Color.note).padding(.bottom, 4)
            } else {
                Text("No controller connected.\nPair one in Settings › Bluetooth, or plug it into USB-C — it is picked up automatically.")
                    .font(.footnote).foregroundStyle(Color.note).padding(.bottom, 4)
            }

            // UAE joyport1 is the physical Amiga joystick port (port 2 on
            // the case); joyport0 is the mouse port (port 1).
            MenuRow(icon: port == 1 ? "checkmark.circle.fill" : "circle",
                    title: "Joystick Port — games (default)",
                    detail: "Where nearly every game expects player 1.") { port = 1; apply() }
            MenuRow(icon: port == 0 ? "checkmark.circle.fill" : "circle",
                    title: "Mouse Port — replaces mouse",
                    detail: "For the few games that read the other port. The mouse stops working meanwhile.") { port = 0; apply() }
            MenuRow(icon: port == -1 ? "checkmark.circle.fill" : "circle",
                    title: "Off — use on-screen joystick",
                    detail: "Amigo ignores the controller.") { port = -1; apply() }

            Divider().padding(.vertical, 4)

            MenuRow(icon: cd32 ? "checkmark.circle.fill" : "circle",
                    title: "CD32 Pad Mode (red/blue/… buttons)",
                    active: cd32,
                    detail: "Gives games all seven buttons of the CD32 pad. Leave off for ordinary Amiga games.") { cd32.toggle(); apply() }
            MenuRow(icon: autofire ? "checkmark.circle.fill" : "circle",
                    title: "Autofire",
                    active: autofire,
                    detail: "Holding the fire button shoots repeatedly.") { autofire.toggle(); apply() }
        }
    }
}

struct HardDrivePicker: View {
    let onDone: () -> Void
    private var images: [URL] {
        ConfigStore.mediaFiles(in: ConfigStore.hardDrivesDir, extensions: ["hdf", "hdz", "vhd"])
    }
    private var mounted: [ConfigStore.MountedDrive] { ConfigStore.mountedHardfiles }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Button(action: onDone) { Label("Back", systemImage: "chevron.left") }
                    .buttonStyle(.plain)
                Spacer()
                Text("Hard Drives").font(.headline)
            }
            .padding(.bottom, 6)
            Text("Mount several HDF images or folders at once — they appear as DH0:, DH1:, DH2:… Adding or ejecting one restarts the Amiga.")
                .font(.footnote).foregroundStyle(Color.note).padding(.bottom, 4)

            // The fresh-install footgun: most ready-made Workbench images
            // are built for RTG, and with no graphics card configured they
            // boot to a PAL screen (or nothing recognisable) with no clue
            // why. Cheaper to say so here than to have someone conclude
            // the image is broken.
            if !mounted.isEmpty && (Int(ConfigStore.currentValue("gfxcard_size") ?? "0") ?? 0) == 0 {
                Text("No RTG graphics card is configured. Workbench images built for RTG (most 3.x installs) will not reach their normal screen — set Machine → RTG Graphics Card to 16 MB.")
                    .font(.caption).foregroundStyle(.orange)
                    .padding(.horizontal, 4).padding(.bottom, 4)
            }

            if !mounted.isEmpty {
                Text("MOUNTED").font(.caption2.weight(.semibold))
                    .foregroundStyle(Color.note).padding(.top, 2)
                ForEach(mounted) { drive in
                    MenuRow(icon: "eject",
                            title: "\(drive.volume)  \(drive.name)" + (drive.isFolder ? "  · folder" : ""),
                            active: true) {
                        ConfigStore.unmountHardfile(unit: drive.unit)
                        onDone()
                    }
                }
                if mounted.count > 1 {
                    MenuRow(icon: "eject.fill", title: "Eject All (\(mounted.count))") {
                        ConfigStore.unmountAllHardfiles()
                        onDone()
                    }
                }
                Divider().padding(.vertical, 4)
            }

            if images.isEmpty {
                Text("No HDF images found.\nDrop .hdf files into Files › Amigo › HardDrives.")
                    .font(.footnote).foregroundStyle(Color.note).padding(.vertical, 8)
            } else {
                Text(mounted.isEmpty ? "AVAILABLE" : "ADD ANOTHER")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Color.note).padding(.top, 2)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(images, id: \.self) { url in
                        let isUp = ConfigStore.isMounted(url: url)
                        MenuRow(icon: isUp ? "checkmark.circle.fill" : "internaldrive",
                                title: ConfigStore.relativeName(url, in: ConfigStore.hardDrivesDir)
                                    + (isUp ? "  · mounted" : ""),
                                active: isUp) {
                            // Mounting an already-mounted image would give
                            // the Amiga two identical volumes; the row is a
                            // no-op rather than an error.
                            guard !isUp else { return }
                            ConfigStore.mountHardfile(url: url)
                            onDone()
                        }
                    }
                }
            }
            .frame(maxHeight: 420)

            Divider().padding(.vertical, 4)
            // GitHub #4: a folder as a drive, read and write, for moving
            // files to and from the Amiga without rebuilding an HDF. The
            // picker opens in HardDrives; any folder in Files works.
            MenuRow(icon: "folder.badge.plus",
                    title: "Add Folder as Drive…",
                    detail: "The Amiga sees the folder as a disk and can read and write it. Pick one in Files › Amigo › HardDrives, iCloud Drive or another place in Files.") {
                FolderPickerPresenter.shared.present { onDone() }
            }
        }
    }
}

struct CDPicker: View {
    let onDone: () -> Void
    private var images: [URL] {
        ConfigStore.mediaFiles(in: ConfigStore.cdsDir,
                               extensions: ["cue", "ccd", "mds", "nrg", "iso", "chd"])
    }
    private var mounted: String? { ConfigStore.currentCD }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Button(action: onDone) { Label("Back", systemImage: "chevron.left") }
                    .buttonStyle(.plain)
                Spacer()
                Text("CD-ROM").font(.headline)
            }
            .padding(.bottom, 6)
            Text("CDs are not just for the CD32 — CDTV and any Amiga with a CD drive can read them. Inserting one restarts the Amiga, and on a non-CD32 machine Amigo adds a SCSI CD drive so the Amiga can see it (you still need a CD filesystem in Workbench). For CD32 titles, switch on the console preset below.")
                .font(.footnote).foregroundStyle(Color.note).padding(.bottom, 4)

            if !ConfigStore.cd32Active {
                MenuRow(icon: "gamecontroller",
                        title: "Switch to CD32 console…") {
                    ConfigStore.applyCD32()
                    onDone()
                }
                if !ConfigStore.cd32ROMLikelyPresent {
                    Text("No CD32 Kickstart found — put the CD32 ROM (and its extended ROM) into Files › Amigo › Kickstarts first, or the console can't start.")
                        .font(.footnote).foregroundStyle(.orange).padding(.bottom, 2)
                }
            } else {
                Text("CD32 console active — leave it via a preset in the Machine panel.")
                    .font(.footnote).foregroundStyle(Color.note).padding(.bottom, 2)
            }
            if mounted != nil {
                MenuRow(icon: "eject", title: "Eject CD") {
                    ConfigStore.ejectCD()
                    onDone()
                }
            }
            Divider().padding(.vertical, 4)
            if images.isEmpty {
                Text("No CD images found.\nDrop .cue (+bin), .ccd, .mds, .nrg or .iso files into Files › Amigo › CDs.")
                    .font(.footnote).foregroundStyle(Color.note).padding(.vertical, 8)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(images, id: \.self) { url in
                        MenuRow(icon: mounted?.contains(url.path) == true ? "checkmark.circle.fill" : "opticaldisc",
                                title: ConfigStore.relativeName(url, in: ConfigStore.cdsDir)) {
                            ConfigStore.mountCD(url: url)
                            onDone()
                        }
                    }
                }
            }
            .frame(maxHeight: 380)
        }
    }
}

struct FloppyPicker: View {
    let drive: Int
    let onDone: () -> Void

    private var floppyDir: URL {
        ConfigStore.winuaeDir.appendingPathComponent("Floppies")
    }

    private var images: [URL] {
        ConfigStore.mediaFiles(in: floppyDir,
                               extensions: ["adf", "adz", "dms", "ipf", "zip", "gz",
                                            "lha", "lzh", "lzx", "7z"])
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Button(action: onDone) {
                    Label("Back", systemImage: "chevron.left").labelStyle(.titleAndIcon)
                }
                .buttonStyle(.plain)
                Spacer()
                Text("Insert DF\(drive)").font(.headline)
            }
            .padding(.bottom, 6)

            if images.isEmpty {
                Text("No disk images found.\nDrop .adf files into Files › Amigo › Floppies.")
                    .font(.footnote)
                    .foregroundStyle(Color.note)
                    .padding(.vertical, 8)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(images, id: \.self) { url in
                        MenuRow(icon: "opticaldiscdrive",
                                title: ConfigStore.relativeName(url, in: floppyDir)) {
                            NSLog("iPadUAE overlay: insert DF%d %@", drive, url.path)
                            ipaduae_insert_floppy(Int32(drive), url.path)
                            onDone()
                        }
                    }
                }
            }
            .frame(maxHeight: 460)
        }
    }
}
