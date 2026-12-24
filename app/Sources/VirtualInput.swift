// Virtual Amiga keyboard and joystick overlays.
//
// Both send SDL scancodes through ipaduae_send_key into the core's Unix
// input layer — the exact path hardware keyboards use, so WinUAE's own
// SDL→Amiga key mapping applies. The joystick relies on the default
// config's `joyport1=kbd2` (keyboard layout B: cursor keys + right Ctrl).

import SwiftUI
import UIKit

/// iPhone screens get compact input overlays; iPad keeps the original
/// sizes everywhere.
let inputCompact = UIDevice.current.userInterfaceIdiom == .phone

// SDL3 scancodes (USB HID usage IDs).
enum SC {
    static let a = 4, b = 5, c = 6, d = 7, e = 8, f = 9, g = 10, h = 11, i = 12
    static let j = 13, k = 14, l = 15, m = 16, n = 17, o = 18, p = 19, q = 20
    static let r = 21, s = 22, t = 23, u = 24, v = 25, w = 26, x = 27, y = 28, z = 29
    static let n1 = 30, n2 = 31, n3 = 32, n4 = 33, n5 = 34, n6 = 35, n7 = 36
    static let n8 = 37, n9 = 38, n0 = 39
    static let ret = 40, esc = 41, backspace = 42, tab = 43, space = 44
    static let minus = 45, equals = 46, lbracket = 47, rbracket = 48
    /// Not 49: the core maps that to the Amiga's extra key next to Return
    /// ($2B), which types nothing on the US keymap. 50 is its real \ key.
    static let backslash = 50
    static let semicolon = 51, apostrophe = 52, grave = 53, comma = 54, period = 55, slash = 56
    static let capslock = 57
    static let f1 = 58, f2 = 59, f3 = 60, f4 = 61, f5 = 62, f6 = 63, f7 = 64
    static let f8 = 65, f9 = 66, f10 = 67
    static let del = 76, right = 79, left = 80, down = 81, up = 82
    static let help = 117
    static let kpDivide = 84, kpMultiply = 85, kpMinus = 86, kpPlus = 87, kpEnter = 88
    static let kp1 = 89, kp2 = 90, kp3 = 91, kp4 = 92, kp5 = 93, kp6 = 94
    static let kp7 = 95, kp8 = 96, kp9 = 97, kp0 = 98, kpPeriod = 99
    static let lctrl = 224, lshift = 225, lalt = 226, lamiga = 227
    static let rctrl = 228, rshift = 229, ralt = 230, ramiga = 231
}

struct Key: Identifiable {
    let id = UUID()
    let label: String
    let code: Int
    var width: CGFloat = 1
    var modifier = false

    /// What VoiceOver says for keys whose cap is a symbol or short form.
    var spokenLabel: String {
        switch code {
        case SC.lamiga: return "Left Amiga"
        case SC.ramiga: return "Right Amiga"
        case SC.up: return "Up Arrow"
        case SC.down: return "Down Arrow"
        case SC.left: return "Left Arrow"
        case SC.right: return "Right Arrow"
        case SC.backspace: return "Backspace"
        case SC.kpEnter: return "Enter"
        default: return label
        }
    }
}

struct AmigaKeyboardView: View {
    // Every row deliberately totals the same 15.0 key-units, so one unit
    // width fits all of them and the block ends flush on the right. The
    // slack each row would otherwise leave is absorbed by the key a real
    // Amiga keyboard makes oversized anyway (Esc/Del/Help, Backspace,
    // Return, Caps, the Shifts, Space) rather than by padding the edge.
    static let rows: [[Key]] = [
        [Key(label: "Esc", code: SC.esc, width: 1.5), Key(label: "F1", code: SC.f1), Key(label: "F2", code: SC.f2),
         Key(label: "F3", code: SC.f3), Key(label: "F4", code: SC.f4), Key(label: "F5", code: SC.f5),
         Key(label: "F6", code: SC.f6), Key(label: "F7", code: SC.f7), Key(label: "F8", code: SC.f8),
         Key(label: "F9", code: SC.f9), Key(label: "F10", code: SC.f10),
         Key(label: "Del", code: SC.del, width: 1.75), Key(label: "Help", code: SC.help, width: 1.75)],
        [Key(label: "`", code: SC.grave), Key(label: "1", code: SC.n1), Key(label: "2", code: SC.n2),
         Key(label: "3", code: SC.n3), Key(label: "4", code: SC.n4), Key(label: "5", code: SC.n5),
         Key(label: "6", code: SC.n6), Key(label: "7", code: SC.n7), Key(label: "8", code: SC.n8),
         Key(label: "9", code: SC.n9), Key(label: "0", code: SC.n0), Key(label: "-", code: SC.minus),
         Key(label: "=", code: SC.equals), Key(label: "\\", code: SC.backslash),
         Key(label: "⌫", code: SC.backspace)],
        [Key(label: "Tab", code: SC.tab, width: 1.5), Key(label: "Q", code: SC.q), Key(label: "W", code: SC.w),
         Key(label: "E", code: SC.e), Key(label: "R", code: SC.r), Key(label: "T", code: SC.t),
         Key(label: "Y", code: SC.y), Key(label: "U", code: SC.u), Key(label: "I", code: SC.i),
         Key(label: "O", code: SC.o), Key(label: "P", code: SC.p), Key(label: "[", code: SC.lbracket),
         Key(label: "]", code: SC.rbracket), Key(label: "Return", code: SC.ret, width: 1.5)],
        [Key(label: "Ctrl", code: SC.lctrl, width: 1.5, modifier: true),
         Key(label: "Caps", code: SC.capslock, width: 2.5),
         Key(label: "A", code: SC.a), Key(label: "S", code: SC.s), Key(label: "D", code: SC.d),
         Key(label: "F", code: SC.f), Key(label: "G", code: SC.g), Key(label: "H", code: SC.h),
         Key(label: "J", code: SC.j), Key(label: "K", code: SC.k), Key(label: "L", code: SC.l),
         Key(label: ";", code: SC.semicolon), Key(label: "'", code: SC.apostrophe)],
        [Key(label: "Shift", code: SC.lshift, width: 2.25, modifier: true), Key(label: "Z", code: SC.z),
         Key(label: "X", code: SC.x), Key(label: "C", code: SC.c), Key(label: "V", code: SC.v),
         Key(label: "B", code: SC.b), Key(label: "N", code: SC.n), Key(label: "M", code: SC.m),
         Key(label: ",", code: SC.comma), Key(label: ".", code: SC.period), Key(label: "/", code: SC.slash),
         Key(label: "Shift", code: SC.rshift, width: 1.75, modifier: true), Key(label: "↑", code: SC.up)],
        [Key(label: "A⃝", code: SC.lamiga, modifier: true), Key(label: "Alt", code: SC.lalt, modifier: true),
         Key(label: "Space", code: SC.space, width: 8), Key(label: "Alt", code: SC.ralt, modifier: true),
         Key(label: "A⃝", code: SC.ramiga, modifier: true),
         Key(label: "←", code: SC.left), Key(label: "↓", code: SC.down), Key(label: "→", code: SC.right)],
    ]

    /// Fold layouts provide a budget for the entire keyboard, including
    /// its outer padding, and can use closer keys in a narrow book pane.
    var maxHeight: CGFloat = .infinity
    var foldKeySpacing: CGFloat? = nil

    private var keySpacing: CGFloat { foldKeySpacing ?? 5 }
    private var vSpacing: CGFloat { maxHeight.isFinite ? 3 : 5 }

    private var rowHeight: CGFloat {
        let chrome: CGFloat = (foldKeySpacing == nil ? 16 : 32)
            + CGFloat(Self.rows.count - 1) * vSpacing
        let fit = (maxHeight - chrome) / CGFloat(Self.rows.count)
        return min(40, max(foldKeySpacing == nil ? 21 : 1, fit))
    }

    /// Key-unit width for one row. Every row carries the same 15.0 units
    /// but a different key count, so the gaps between keys (fixed at
    /// `spacing`) eat a different amount per row — the unit is therefore
    /// solved per row so all six end flush on the right. The residual
    /// difference in key width between rows is under 5%.
    private func keyUnit(for width: CGFloat, row: [Key]) -> CGFloat {
        let units = row.reduce(0) { $0 + $1.width }
        let gaps = CGFloat(row.count - 1) * keySpacing
        return max(1, (width - gaps) / max(units, 0.001))
    }

    /// Outer height of the keyboard, padding included, for a given
    /// `maxHeight`. The numpad beside it uses this to match it exactly.
    static func outerHeight(maxHeight: CGFloat) -> CGFloat {
        let kb = AmigaKeyboardView(maxHeight: maxHeight)
        return CGFloat(rows.count) * kb.rowHeight
            + CGFloat(rows.count - 1) * kb.vSpacing + 16 + 16
    }

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: vSpacing) {
                ForEach(0..<Self.rows.count, id: \.self) { r in
                    let row = Self.rows[r]
                    let unit = keyUnit(for: geo.size.width, row: row)
                    HStack(spacing: keySpacing) {
                        ForEach(row) { key in
                            KeyButton(key: key,
                                      width: unit * key.width,
                                      height: rowHeight)
                        }
                    }
                }
            }
        }
        .frame(height: CGFloat(Self.rows.count) * rowHeight
                     + CGFloat(Self.rows.count - 1) * vSpacing + 16)
        .padding(8)
        .background(.black.opacity(0.6), in: RoundedRectangle(cornerRadius: 12))
    }
}

struct KeyButton: View {
    let key: Key
    let width: CGFloat
    let height: CGFloat
    @State private var pressed = false
    @State private var latched = false

    private var isActive: Bool { pressed || latched }

    var body: some View {
        Text(key.label)
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(isActive ? .white : .white.opacity(0.92))
            .minimumScaleFactor(0.6)
            .lineLimit(1)
            .frame(width: width, height: height)
            .background(
                RoundedRectangle(cornerRadius: 7)
                    .fill(isActive ? Color.red.opacity(0.85)
                          : (key.modifier ? Color.white.opacity(0.26) : Color.white.opacity(0.16)))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 7)
                    .strokeBorder(.white.opacity(0.12), lineWidth: 0.5)
            )
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard !pressed else { return }
                        pressed = true
                        if key.modifier {
                            latched.toggle()
                            ipaduae_send_key(Int32(key.code), latched ? 1 : 0)
                        } else {
                            ipaduae_send_key(Int32(key.code), 1)
                        }
                    }
                    .onEnded { _ in
                        pressed = false
                        if !key.modifier {
                            ipaduae_send_key(Int32(key.code), 0)
                        }
                    }
            )
            .accessibilityElement()
            .accessibilityLabel(key.spokenLabel)
            .accessibilityAddTraits(latched ? [.isKeyboardKey, .isSelected] : .isKeyboardKey)
            .accessibilityAction {
                if key.modifier {
                    latched.toggle()
                    ipaduae_send_key(Int32(key.code), latched ? 1 : 0)
                } else {
                    sendKeyTap(key.code, delay: 0)
                }
            }
            .onDisappear {
                if key.modifier ? latched : pressed {
                    ipaduae_send_key(Int32(key.code), 0)
                }
                pressed = false
                latched = false
            }
    }
}

/// Compact function-key strip (F1–F10) for Amiga apps — the iPad Magic
/// Keyboard has no function row, so this is the only way to send them.
struct FunctionKeyBar: View {
    var compact = inputCompact

    private static let fkeys: [(String, Int)] = [
        ("F1", SC.f1), ("F2", SC.f2), ("F3", SC.f3), ("F4", SC.f4), ("F5", SC.f5),
        ("F6", SC.f6), ("F7", SC.f7), ("F8", SC.f8), ("F9", SC.f9), ("F10", SC.f10),
    ]

    var body: some View {
        // One 10-key strip on iPad; two rows of five on iPhone, where the
        // strip would overflow a portrait screen.
        let rows = compact
            ? [Array(Self.fkeys[0..<5]), Array(Self.fkeys[5..<10])]
            : [Self.fkeys]
        VStack(spacing: 5) {
            ForEach(0..<rows.count, id: \.self) { r in
                HStack(spacing: 5) {
                    ForEach(rows[r], id: \.1) { label, code in
                        KeyButton(key: Key(label: label, code: code), width: 52, height: 38)
                    }
                }
            }
        }
        .padding(6)
        .background(.black.opacity(0.6), in: RoundedRectangle(cornerRadius: 10))
    }
}

/// Numeric keypad — WHDLoad quit keys and many tools live here; the iPad
/// Magic Keyboard has no numpad.
struct NumpadView: View {
    /// Key size. The defaults are the free-floating pad; beside the Amiga
    /// keyboard the caller sizes the keys to line up with it.
    var keyWidth: CGFloat = 46
    var keyHeight: CGFloat = 40

    /// Width of the pad, padding included, for a given key width.
    static func outerWidth(keyWidth: CGFloat) -> CGFloat { 4 * keyWidth + 3 * 5 + 12 }

    private static let grid: [[(String, Int)]] = [
        [("7", SC.kp7), ("8", SC.kp8), ("9", SC.kp9), ("/", SC.kpDivide)],
        [("4", SC.kp4), ("5", SC.kp5), ("6", SC.kp6), ("*", SC.kpMultiply)],
        [("1", SC.kp1), ("2", SC.kp2), ("3", SC.kp3), ("-", SC.kpMinus)],
        [("0", SC.kp0), (".", SC.kpPeriod), ("En", SC.kpEnter), ("+", SC.kpPlus)],
    ]

    var body: some View {
        VStack(spacing: 5) {
            ForEach(0..<Self.grid.count, id: \.self) { r in
                HStack(spacing: 5) {
                    ForEach(0..<Self.grid[r].count, id: \.self) { c in
                        let (label, code) = Self.grid[r][c]
                        KeyButton(key: Key(label: label, code: code), width: keyWidth, height: keyHeight)
                    }
                }
            }
        }
        .padding(6)
        .background(.black.opacity(0.6), in: RoundedRectangle(cornerRadius: 10))
    }
}

/// D-pad + fire button driving keyboard-layout-B joystick (joyport1=kbd2).
struct VirtualJoystickView: View {
    var paneDiameter: CGFloat? = nil
    @ObservedObject private var state = OverlayState.shared
    @State private var activeCodes: Set<Int> = []
    @State private var firePressed = false
    @State private var autoFireTimer: Timer?
    @State private var autoFireDown = false

    private func setDirection(_ codes: Set<Int>) {
        for c in activeCodes.subtracting(codes) { ipaduae_send_key(Int32(c), 0) }
        for c in codes.subtracting(activeCodes) { ipaduae_send_key(Int32(c), 1) }
        activeCodes = codes
    }

    // Compact circles on iPhone; the drag math scales with the size.
    private var dpadSize: CGFloat { paneDiameter ?? (inputCompact ? 120 : 150) }
    private var fireSize: CGFloat { paneDiameter.map { max(44, $0 * 0.8) } ?? (inputCompact ? 90 : 110) }
    private var deadZone: CGFloat { paneDiameter.map { $0 * 0.125 } ?? (inputCompact ? 15 : 18) }

    var body: some View {
        HStack {
            // D-pad: drag anywhere in the circle; 8-way via dead zone.
            Circle()
                .fill(.white.opacity(activeCodes.isEmpty ? 0.12 : 0.24))
                .frame(width: dpadSize, height: dpadSize)
                .overlay(Circle().stroke(.red.opacity(activeCodes.isEmpty ? 0.5 : 0.9), lineWidth: 2))
                .accessibilityElement()
                .accessibilityLabel("Joystick")
                .interactiveArea("joy-dpad")
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { v in
                            let c = dpadSize / 2
                            let dx = v.location.x - c, dy = v.location.y - c
                            var codes: Set<Int> = []
                            if dx < -deadZone { codes.insert(SC.left) }
                            if dx > deadZone { codes.insert(SC.right) }
                            if dy < -deadZone { codes.insert(SC.up) }
                            if dy > deadZone { codes.insert(SC.down) }
                            setDirection(codes)
                        }
                        .onEnded { _ in setDirection([]) }
                )
            Spacer()
            // Fire button (right Ctrl in layout B).
            Circle()
                .fill(.red.opacity(firePressed ? 0.95 : 0.55))
                .frame(width: fireSize, height: fireSize)
                .overlay(
                    VStack(spacing: 1) {
                        Text("FIRE").font(.headline).foregroundStyle(.white)
                        if state.autoFireRate > 0 {
                            Text("AUTO \(state.autoFireRate)")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.white.opacity(0.85))
                        }
                    }
                )
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Fire")
                .interactiveArea("joy-fire")
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { _ in
                            guard !firePressed else { return }
                            firePressed = true
                            if state.autoFireRate > 0 {
                                startAutoFire()
                            } else {
                                ipaduae_send_key(Int32(SC.rctrl), 1)
                            }
                        }
                        .onEnded { _ in releaseFire() }
                )
        }
        .padding(.horizontal, paneDiameter == nil ? (inputCompact ? 24 : 40) : 12)
        .padding(.bottom, paneDiameter == nil ? (inputCompact ? 16 : 30) : 0)
        .onDisappear {
            setDirection([])
            releaseFire()
        }
    }

    private func releaseFire() {
        guard firePressed else { return }
        firePressed = false
        stopAutoFire()
        ipaduae_send_key(Int32(SC.rctrl), 0)
    }

    /// Toggle FIRE at `autoFireRate` shots per second for as long as the
    /// button is held. One "shot" is a down and an up, so the timer runs
    /// at twice the rate and flips state on each tick.
    private func startAutoFire() {
        stopAutoFire()
        autoFireDown = false
        let halfPeriod = 1.0 / (Double(max(1, state.autoFireRate)) * 2.0)
        // Fire immediately so the first shot has no perceptible lag.
        autoFireDown = true
        ipaduae_send_key(Int32(SC.rctrl), 1)
        let t = Timer(timeInterval: halfPeriod, repeats: true) { _ in
            autoFireDown.toggle()
            ipaduae_send_key(Int32(SC.rctrl), autoFireDown ? 1 : 0)
        }
        // .common so it keeps ticking while the user is dragging the
        // D-pad with the other thumb — tracking mode would starve it.
        RunLoop.main.add(t, forMode: .common)
        autoFireTimer = t
    }

    private func stopAutoFire() {
        autoFireTimer?.invalidate()
        autoFireTimer = nil
        autoFireDown = false
    }
}
