// Machine configuration panel: CPU, RAM, RTG graphics, networking.
// Edits are staged locally and applied with a restart of the emulated
// machine (config rewrite + uae_restart, like the desktop GUI).

import SwiftUI

struct MachinePanel: View {
    let onDone: () -> Void
    @State private var m = ConfigStore.currentMachine()
    private let initial = ConfigStore.currentMachine()
    @ObservedObject private var state = OverlayState.shared
    @ObservedObject private var lowPower = LowPowerSpeed.shared

    private var speedNote: String {
        if m.cpu == 68000 { return "68000 runs cycle-exact — always original speed." }
        switch m.speed {
        case .original: return "Paces like real hardware — coolest and easiest on the battery."
        case .double: return "Twice the original CPU speed, still paced to real time, so the device can rest."
        case .maximum: return "Uses all available power for the fastest Amiga. Runs warm, even when the Amiga is idle."
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Button(action: onDone) { Label("Back", systemImage: "chevron.left") }
                    .buttonStyle(.plain)
                Spacer()
                Text("Machine").font(.headline)
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Presets").font(.caption).foregroundStyle(Color.note)
                    HStack(spacing: 6) {
                        presetChip("A500", .a500)
                        presetChip("A1200", .a1200)
                        presetChip("A1200 Turbo", .turbo)
                        presetChip("RTG + Net", .rtgStation)
                        cd32Chip
                    }
                    note("A500 for most floppy games, A1200 for AGA games and WHDLoad. Turbo is an A1200 with a faster CPU and more memory; RTG + Net adds a graphics card and internet for Workbench.")
                    if ConfigStore.cd32Active {
                        Text("CD32 console active — WinUAE's built-in CD32 machine with its own Kickstart. Applying any preset or setting below switches back to a computer.")
                            .font(.footnote).foregroundStyle(Color.note)
                    }

                    Text("CPU").font(.caption).foregroundStyle(Color.note)
                    Picker("CPU", selection: $m.cpu) {
                        Text("68000").tag(68000)
                        Text("020").tag(68020)
                        Text("030").tag(68030)
                        Text("040").tag(68040)
                        Text("060").tag(68060)
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: m.cpu) { _, newCPU in
                        // MMU on is more authentic for 040/060 — real ones
                        // have one and SysInfo reports IN USE — and it is
                        // what Enforcer/MuForce need. It is NOT faster: it
                        // costs 1.84x on integer and 2.45-2.83x on memory
                        // work (measured on the M4 iPad 2026-08-23, single
                        // variable, docs/PERFORMANCE-2026-08-23.md). Keeping
                        // it on is a deliberate decision — see that file's
                        // section 1 before "optimising" this line away.
                        if newCPU >= 68040 { m.mmu = true }
                        if newCPU < 68030 { m.mmu = false }
                        m.fpu = nil   // the new CPU's usual FPU
                    }

                    note("The processor. 68000 is the A500, 020 the A1200. 040 and 060 are fast accelerator cards; some old games fail on them.")

                    if m.cpu == 68020 || m.cpu == 68030 {
                        Text("FPU").font(.caption).foregroundStyle(Color.note)
                        Picker("FPU", selection: Binding(
                            get: { m.fpu ?? (m.cpu == 68030 ? 68882 : 0) },
                            set: { m.fpu = $0 })) {
                            Text("None").tag(0)
                            Text("68881").tag(68881)
                            Text("68882").tag(68882)
                        }
                        .pickerStyle(.segmented)
                        note("The maths coprocessor. Most games need none; 3D, ray tracing and some demos use it. The 68882 is the faster one.")
                    }

                    Text("CPU Speed").font(.caption).foregroundStyle(Color.note)
                    Picker("CPU Speed", selection: $m.speed) {
                        ForEach(ConfigStore.Machine.Speed.allCases, id: \.self) { step in
                            Text(step.label).tag(step)
                        }
                    }
                    .pickerStyle(.segmented)
                    .disabled(m.cpu == 68000)
                    Text(speedNote)
                        .font(.footnote).foregroundStyle(Color.note)
                    if lowPower.holding {
                        Text("Low Power Mode is on: running at Original until it ends. Your setting is kept.")
                            .font(.footnote).foregroundStyle(.orange)
                    }

                    // Next to the speed, not only under Display: Maximum with
                    // sync on is the cool-but-fast combination. Applies live.
                    Toggle("Display Sync", isOn: Binding(
                        get: { state.vsync },
                        set: { state.setVsync($0) }))
                        .font(.subheadline)
                    Text("Paces frames to the screen. Applies straight away — no restart. With Maximum, it lets the device rest between frames: still fast, and cooler.")
                        .font(.footnote).foregroundStyle(Color.note)

                    Text("Chipset").font(.caption).foregroundStyle(Color.note)
                    // ECS is full ECS (Agnus *and* Denise), as in an A600 or
                    // A500+. It used to write ecs_agnus, which keeps the OCS
                    // Denise: identify.library then says "NearlyECS" and the
                    // ECS screen modes are missing (issue #9). A config that
                    // still says ecs_agnus (the A500 preset, older saves)
                    // shows as ECS and keeps its value until a chipset is
                    // actually picked.
                    Picker("Chipset", selection: Binding(
                        get: { m.chipset == "ecs_agnus" ? "ecs" : m.chipset },
                        set: { m.chipset = $0 })) {
                        Text("OCS").tag("ocs")
                        Text("ECS").tag("ecs")
                        Text("AGA").tag("aga")
                    }
                    .pickerStyle(.segmented)
                    note("The graphics generation: OCS for the A500, ECS for the A500+ and A600, AGA for the A1200 and A4000. AGA also runs most older software.")

                    Text("Blitter").font(.caption).foregroundStyle(Color.note)
                    Picker("Blitter", selection: $m.blitter) {
                        ForEach(ConfigStore.Machine.Blitter.allCases, id: \.self) { mode in
                            Text(mode.label).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .disabled(m.cpu == 68000)
                    note(m.cpu == 68000
                         ? "The 68000 runs the blitter cycle-exact, like a real A500."
                         : "The graphics copier. Normal makes the CPU wait for it, as old games expect. Cycle-exact is the most faithful and slower. Immediate is fastest, for Workbench software; some games break with it.")

                    Text("Chip RAM").font(.caption).foregroundStyle(Color.note)
                    Picker("Chip RAM", selection: $m.chipHalfMB) {
                        Text("512 K").tag(1)
                        Text("1 MB").tag(2)
                        Text("2 MB").tag(4)
                    }
                    .pickerStyle(.segmented)
                    note("Memory shared by graphics and sound. 512 K or 1 MB suits A500 games, 2 MB everything later.")

                    Toggle("Slow RAM (512 K)", isOn: Binding(
                        get: { m.slow256K > 0 },
                        set: { m.slow256K = $0 ? 2 : 0 }))
                        .font(.subheadline)
                    note("The A500's memory expansion. Some old games and demos need it, a few fail with it.")

                    Text("Fast RAM").font(.caption).foregroundStyle(Color.note)
                    Picker("Fast RAM", selection: $m.fastMB) {
                        Text("None").tag(0)
                        Text("4 MB").tag(4)
                        Text("8 MB").tag(8)
                    }
                    .pickerStyle(.segmented)
                    note("Extra memory for programs. WHDLoad and Workbench like having some; a few early games do not expect it.")

                    Text("Zorro III Fast RAM (32-bit CPU)").font(.caption).foregroundStyle(Color.note)
                    Picker("Z3 RAM", selection: $m.z3MB) {
                        Text("None").tag(0)
                        Text("64 MB").tag(64)
                        Text("128 MB").tag(128)
                        Text("256 MB").tag(256)
                    }
                    .pickerStyle(.segmented)
                    note("A lot of extra memory for big Workbench setups. Needs an 020 or better.")

                    Text("RTG Graphics Card (uaegfx, Zorro III)").font(.caption).foregroundStyle(Color.note)
                    // 32 MB is deliberately absent. The emulator builds the
                    // board fine at that size ("Card 5: Z3 0x48000000 32M IO
                    // RTG RAM"), but Picasso96 then refuses it — the guest
                    // logs "P96: Could not create graphics board context for
                    // 'Uaegfx'" and RTG never comes up. Verified on device
                    // 2026-08-21: 16 MB works, 32 MB does not, nothing else
                    // in the config differing. It is a silent trap because
                    // the machine still BOOTS, so the risky-change recovery
                    // never fires and the user just loses their screen.
                    Picker("RTG", selection: $m.rtgMB) {
                        Text("Off").tag(0)
                        Text("8 MB").tag(8)
                        Text("16 MB").tag(16)
                    }
                    .pickerStyle(.segmented)
                    note("High-resolution, true-colour Workbench screens. Needs Picasso96 on the Amiga side; games do not use it.")

                    Toggle("Network (bsdsocket.library → host)", isOn: $m.network)
                        .font(.subheadline)
                    note("Amiga programs use this device's internet connection directly, with no TCP/IP stack to install.")

                    Toggle("MMU emulation (68030+)", isOn: $m.mmu)
                        .font(.subheadline)
                        .disabled(m.cpu < 68030)
                    note("Needed by tools such as Enforcer and MuForce. Costs speed, so switch it off if nothing you use asks for it.")

                    // Applied immediately rather than staged with the rest:
                    // WinUAE takes a drive-count change through changed_prefs
                    // without a restart, and multi-disk games are usually
                    // being set up mid-session.
                    Text("Floppy Drives").font(.caption).foregroundStyle(Color.note)
                    Picker("Floppy Drives", selection: Binding(
                        get: { state.floppyDrives },
                        set: { state.applyFloppyDrives($0) })) {
                        Text("DF0").tag(1)
                        Text("+ DF1").tag(2)
                        Text("+ DF2").tag(3)
                        Text("+ DF3").tag(4)
                    }
                    .pickerStyle(.segmented)
                    Text("Extra drives save disk swapping in multi-disk games. Applies straight away — no restart.")
                        .font(.footnote).foregroundStyle(Color.note)

                    if m.z3MB > 0 || m.rtgMB > 0, m.cpu < 68020 {
                        Text("Z3 RAM and RTG need a 32-bit CPU (68020+).")
                            .font(.footnote).foregroundStyle(.red)
                    }
                }
            }
            .frame(maxHeight: 420)

            // Pinned below the scroll area so it is ALWAYS visible: edits
            // are staged and silently lost on Back — testers changed
            // settings, never scrolled to the button, and reported
            // "settings do not stick".
            if m != initial {
                Text("Not applied yet — restart to use these settings.")
                    .font(.footnote).foregroundStyle(.orange)
            }
            Button {
                ConfigStore.apply(machine: m)
                onDone()
            } label: {
                Text(m == initial ? "Restart Amiga" : "Apply & Restart Amiga")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(Color.red.opacity(m == initial ? 0.5 : 0.9),
                                in: RoundedRectangle(cornerRadius: 8))
                    .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
        }
    }

    /// What a setting does, under its control.
    private func note(_ text: String) -> some View {
        Text(text).font(.footnote).foregroundStyle(Color.note)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// CD32 can't be staged in the Machine struct (it's a WinUAE built-in
    /// quickstart, ROMs included) — the chip applies immediately.
    private var cd32Chip: some View {
        Button {
            ConfigStore.applyCD32()
            onDone()
        } label: {
            Text("CD32")
                .font(.footnote.weight(.medium))
                .padding(.horizontal, 8).padding(.vertical, 6)
                .background(ConfigStore.cd32Active ? Color.red.opacity(0.8) : Color.white.opacity(0.15),
                            in: Capsule())
                .foregroundStyle(.primary)
        }
        .buttonStyle(.plain)
    }

    private func presetChip(_ label: String, _ preset: ConfigStore.Machine) -> some View {
        Button {
            m = preset
        } label: {
            Text(label)
                .font(.footnote.weight(.medium))
                .padding(.horizontal, 8).padding(.vertical, 6)
                .background(m == preset ? Color.red.opacity(0.8) : Color.white.opacity(0.15),
                            in: Capsule())
                .foregroundStyle(.primary)
        }
        .buttonStyle(.plain)
    }
}
