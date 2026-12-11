// iOS Low Power Mode holds the emulated CPU at Original speed.
//
// Maximum keeps a host core pegged even while Workbench sits idle
// (docs/BACKLOG.md, Power modes); Original paces like real hardware and
// lets the host sleep. When the user has asked iOS to save power, a
// faster configured step drops to Original, live, and comes back when
// Low Power Mode ends. The override goes through changed_prefs only and
// never into the config file: the saved machine stays what the user chose.

import Foundation

final class LowPowerSpeed: ObservableObject {
    static let shared = LowPowerSpeed()

    /// True while Low Power Mode holds the CPU at Original in place of a
    /// faster configured step. The menu label reads it.
    @Published private(set) var holding = false

    private var timer: Timer?
    private var started = false

    #if DEBUG && targetEnvironment(simulator)
    /// The simulator cannot switch Low Power Mode. Flip a stand-in with
    ///   xcrun simctl spawn <sim> notifyutil -p de.amiga-imager.uae.toggleLowPower
    private var simulatedLowPower = false
    #endif

    private var lowPowerEnabled: Bool {
        #if DEBUG && targetEnvironment(simulator)
        if simulatedLowPower { return true }
        #endif
        return ProcessInfo.processInfo.isLowPowerModeEnabled
    }

    /// Called once the core runs (OverlayInstaller).
    func start() {
        guard !started else { return }
        started = true
        NSLog("iPadUAE speed: configured %@, core step %d",
              ConfigStore.currentSpeed.label, ipaduae_cpu_speed_step())
        NotificationCenter.default.addObserver(
            forName: .NSProcessInfoPowerStateDidChange,
            object: nil, queue: .main) { [weak self] _ in
            self?.update()
        }
        #if DEBUG && targetEnvironment(simulator)
        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(), nil, { _, _, _, _, _ in
                DispatchQueue.main.async {
                    LowPowerSpeed.shared.simulatedLowPower.toggle()
                    NSLog("iPadUAE speed: simulated Low Power Mode %@",
                          LowPowerSpeed.shared.simulatedLowPower ? "on" : "off")
                    LowPowerSpeed.shared.update()
                }
            }, "de.amiga-imager.uae.toggleLowPower" as CFString, nil, .deliverImmediately)
        #endif
        update()
    }

    /// Re-evaluates Low Power Mode against the configured step. Also called
    /// after a restart, which may have changed the configured step.
    func update() {
        guard started else { return }
        let lowPower = lowPowerEnabled
        let configured = ConfigStore.currentSpeed
        let hold = lowPower && configured != .original
        if hold {
            ipaduae_set_cpu_speed_step(Int32(ConfigStore.Machine.Speed.original.rawValue))
            if timer == nil {
                // A restart reloads the config and with it the configured
                // step; re-assert until Low Power Mode ends.
                let t = Timer(timeInterval: 2, repeats: true) { [weak self] _ in
                    self?.reassert()
                }
                RunLoop.main.add(t, forMode: .common)
                timer = t
            }
        } else {
            timer?.invalidate()
            timer = nil
            if holding {
                // Back to the previous setting: the one in the config.
                ipaduae_set_cpu_speed_step(Int32(configured.rawValue))
            }
        }
        if hold != holding {
            NSLog("iPadUAE speed: %@", hold
                  ? "Low Power Mode, holding Original (configured \(configured.label))"
                  : "back to configured \(configured.label)")
            holding = hold
        }
    }

    private func reassert() {
        guard lowPowerEnabled,
              ConfigStore.currentSpeed != .original else {
            update()
            return
        }
        if ipaduae_cpu_speed_step() != Int32(ConfigStore.Machine.Speed.original.rawValue) {
            NSLog("iPadUAE speed: re-applying Original after a config reload")
            ipaduae_set_cpu_speed_step(Int32(ConfigStore.Machine.Speed.original.rawValue))
        }
    }
}
