// The standard iOS keyboard as an alternative to the Amiga one.
//
// iOS hands over finished characters, not key presses: there is no "key
// held down", and no Ctrl, Alt, Amiga, Esc, Help or function keys. So
// characters are typed on the Amiga as key taps, and a bar above the
// keyboard carries the keys it lacks. Games that hold keys need the Amiga
// keyboard, which stays available and stays the default.

import SwiftUI
import UIKit

/// Types characters as Amiga key taps, one after the other.
///
/// Not through ipaduae_clipboard_type_text: each call there replaces what
/// is still waiting, which loses letters at normal typing speed, and it
/// knows nothing of held modifiers.
final class AmigaTyper {
    static let shared = AmigaTyper()

    struct Stroke { let code: Int; var modifiers: [Int] }

    private var queue: [Stroke] = []
    private var running = false
    /// The Amiga reads its keyboard once per frame: keep each state for two.
    private let hold = 0.04

    private static let plain: [Character: Int] = {
        var map: [Character: Int] = [
            " ": SC.space, "\n": SC.ret, "\r": SC.ret, "\t": SC.tab,
            "`": SC.grave, "-": SC.minus, "=": SC.equals, "\\": SC.backslash,
            "[": SC.lbracket, "]": SC.rbracket, ";": SC.semicolon, "'": SC.apostrophe,
            ",": SC.comma, ".": SC.period, "/": SC.slash, "0": SC.n0,
        ]
        for (i, c) in "abcdefghijklmnopqrstuvwxyz".enumerated() { map[c] = SC.a + i }
        for (i, c) in "123456789".enumerated() { map[c] = SC.n1 + i }
        return map
    }()

    private static let shifted: [Character: Character] = [
        "~": "`", "!": "1", "@": "2", "#": "3", "$": "4", "%": "5", "^": "6",
        "&": "7", "*": "8", "(": "9", ")": "0", "_": "-", "+": "=", "|": "\\",
        "{": "[", "}": "]", ":": ";", "\"": "'", "<": ",", ">": ".", "?": "/",
    ]

    /// What iOS likes to substitute, back to what an Amiga key can type.
    private static let substitutes: [Character: String] = [
        "\u{2018}": "'", "\u{2019}": "'", "\u{201C}": "\"", "\u{201D}": "\"",
        "\u{201E}": "\"", "\u{2013}": "-", "\u{2014}": "-", "\u{2026}": "...",
        "\u{00A0}": " ",
    ]

    /// Key positions are those of the US keymap, like the Amiga keyboard
    /// overlay and "type the clipboard in". Characters without a key there
    /// (ä, é, €) are dropped.
    static func strokes(for text: String) -> [Stroke] {
        text.flatMap { c in substitutes[c].map(Array.init) ?? [c] }.compactMap { c in
            if let code = plain[c] { return Stroke(code: code, modifiers: []) }
            if let base = shifted[c], let code = plain[base] {
                return Stroke(code: code, modifiers: [SC.lshift])
            }
            if c.isUppercase, let lower = c.lowercased().first, let code = plain[lower] {
                return Stroke(code: code, modifiers: [SC.lshift])
            }
            return nil
        }
    }

    func send(_ strokes: [Stroke]) {
        queue += strokes
        if !running { next() }
    }

    private func next() {
        guard !queue.isEmpty else { running = false; return }
        running = true
        let stroke = queue.removeFirst()
        stroke.modifiers.forEach { ipaduae_send_key(Int32($0), 1) }
        ipaduae_send_key(Int32(stroke.code), 1)
        DispatchQueue.main.asyncAfter(deadline: .now() + hold) { [self] in
            ipaduae_send_key(Int32(stroke.code), 0)
            stroke.modifiers.reversed().forEach { ipaduae_send_key(Int32($0), 0) }
            DispatchQueue.main.asyncAfter(deadline: .now() + hold) { self.next() }
        }
    }
}

/// Invisible first responder that brings up the iOS keyboard. It lives in
/// SDL's view, not in the overlay window: SDL's window stays the key window
/// and hardware key presses still travel up the responder chain to SDL.
final class SystemKeyboard: UIView, UIKeyInput {
    private static var instance: SystemKeyboard?
    private var hardwareKeys = 0
    private var dismissing = false
    private lazy var bar = AmigaKeyBar()

    static func install(in host: UIView) {
        let view = SystemKeyboard(frame: .zero)
        view.isAccessibilityElement = false
        host.addSubview(view)
        instance = view
        let tracker = KeyboardTracker()
        tracker.isUserInteractionEnabled = false
        tracker.translatesAutoresizingMaskIntoConstraints = false
        host.addSubview(tracker)
        host.keyboardLayoutGuide.usesBottomSafeArea = false
        NSLayoutConstraint.activate([
            tracker.topAnchor.constraint(equalTo: host.topAnchor),
            tracker.bottomAnchor.constraint(equalTo: host.keyboardLayoutGuide.topAnchor),
            tracker.leadingAnchor.constraint(equalTo: host.leadingAnchor),
            tracker.widthAnchor.constraint(equalToConstant: 1),
        ])
    }

    static func setVisible(_ visible: Bool) {
        guard let view = instance, view.isFirstResponder != visible else { return }
        if visible {
            // The tap that asked for the keyboard made the overlay window
            // key, and iOS shows no keyboard for a window that is not.
            view.window?.makeKey()
            view.becomeFirstResponder()
        } else {
            view.dismissing = true
            view.resignFirstResponder()
            view.dismissing = false
        }
    }

    override var canBecomeFirstResponder: Bool { true }
    override var inputAccessoryView: UIView? { bar }

    override func resignFirstResponder() -> Bool {
        let resigned = super.resignFirstResponder()
        if resigned {
            bar.releaseModifiers()
            OverlayState.shared.setSystemKeyboardInset(0)
            // The iPad keyboard's own hide key, or a text field in a panel.
            if !dismissing { DispatchQueue.main.async { OverlayState.shared.showKeyboard = false } }
        }
        return resigned
    }

    // A hardware key arrives twice, as a press and as text. SDL has the
    // press, so the text must not type it again.
    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        hardwareKeys += presses.filter { $0.key != nil }.count
        super.pressesBegan(presses, with: event)
    }
    override func pressesEnded(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        hardwareKeys = max(0, hardwareKeys - presses.filter { $0.key != nil }.count)
        super.pressesEnded(presses, with: event)
    }
    override func pressesCancelled(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        hardwareKeys = 0
        super.pressesCancelled(presses, with: event)
    }

    // MARK: UIKeyInput

    /// Always true, or iOS would not send Backspace.
    var hasText: Bool { true }
    func insertText(_ text: String) {
        guard hardwareKeys == 0 else { return }
        bar.type(AmigaTyper.strokes(for: text))
    }
    func deleteBackward() {
        guard hardwareKeys == 0 else { return }
        bar.type([.init(code: SC.backspace, modifiers: [])])
    }

    // MARK: UITextInputTraits — a Shell wants what was typed, not a guess.

    var autocorrectionType: UITextAutocorrectionType = .no
    var autocapitalizationType: UITextAutocapitalizationType = .none
    var spellCheckingType: UITextSpellCheckingType = .no
    var smartQuotesType: UITextSmartQuotesType = .no
    var smartDashesType: UITextSmartDashesType = .no
    var smartInsertDeleteType: UITextSmartInsertDeleteType = .no
    var inlinePredictionType: UITextInlinePredictionType = .no
    var keyboardType: UIKeyboardType = .asciiCapable
    var keyboardAppearance: UIKeyboardAppearance = .dark
}

/// Spans what the docked iOS keyboard leaves free. Not the covered part: that
/// keeps its height through a rotation, so it would not be laid out again and
/// the fraction would go stale. The layout guide rather than
/// the keyboard notifications: their frames are in screen coordinates, which
/// came out wrong on the Duo's outer display.
private final class KeyboardTracker: UIView {
    override func layoutSubviews() {
        super.layoutSubviews()
        guard let host = superview, host.bounds.height > 0 else { return }
        let covered = max(0, 1 - bounds.height / host.bounds.height)
        DispatchQueue.main.async {
            let state = OverlayState.shared
            state.setSystemKeyboardInset(state.systemKeyboard && state.showKeyboard ? covered : 0)
        }
    }
}

/// The keys an iOS keyboard does not have, in one scrolling row above it.
/// Ctrl, Alt and the Amiga keys stay lit until the next key and go with it.
private final class AmigaKeyBar: UIInputView {
    private var modifiers: [Int: UIButton] = [:]
    private var held: [Int] = []

    init() {
        super.init(frame: CGRect(x: 0, y: 0, width: 320, height: 52), inputViewStyle: .keyboard)
        autoresizingMask = .flexibleWidth
        let row = UIStackView()
        row.spacing = 6
        row.alignment = .center
        for (title, label, code) in [("Esc", "Escape", SC.esc), ("Tab", "Tab", SC.tab)] {
            row.addArrangedSubview(key(title, label) { [weak self] in self?.tap(code) })
        }
        for (title, label, code) in [("Ctrl", "Control", SC.lctrl), ("Alt", "Alt", SC.lalt),
                                     ("A⃝", "Left Amiga", SC.lamiga), ("A⃝ R", "Right Amiga", SC.ramiga)] {
            let button = key(title, label) { [weak self] in self?.toggle(code) }
            modifiers[code] = button
            row.addArrangedSubview(button)
        }
        for (title, label, code) in [("←", "Left Arrow", SC.left), ("↑", "Up Arrow", SC.up),
                                     ("↓", "Down Arrow", SC.down), ("→", "Right Arrow", SC.right),
                                     ("Del", "Delete", SC.del), ("Help", "Help", SC.help)] {
            row.addArrangedSubview(key(title, label) { [weak self] in self?.tap(code) })
        }
        for i in 0..<10 {
            row.addArrangedSubview(key("F\(i + 1)", "F\(i + 1)") { [weak self] in self?.tap(SC.f1 + i) })
        }

        let scroll = UIScrollView()
        scroll.showsHorizontalScrollIndicator = false
        scroll.addSubview(row)
        // iPhone keyboards have no hide key of their own.
        let hide = key("", "Hide Keyboard") { OverlayState.shared.showKeyboard = false }
        hide.configuration?.image = UIImage(systemName: "keyboard.chevron.compact.down")
        for view in [scroll, hide, row] as [UIView] { view.translatesAutoresizingMaskIntoConstraints = false }
        addSubview(scroll)
        addSubview(hide)
        let area = safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            scroll.leadingAnchor.constraint(equalTo: area.leadingAnchor, constant: 6),
            scroll.trailingAnchor.constraint(equalTo: hide.leadingAnchor, constant: -6),
            scroll.topAnchor.constraint(equalTo: topAnchor, constant: 4),
            scroll.heightAnchor.constraint(equalToConstant: 44),
            row.leadingAnchor.constraint(equalTo: scroll.contentLayoutGuide.leadingAnchor),
            row.trailingAnchor.constraint(equalTo: scroll.contentLayoutGuide.trailingAnchor),
            row.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor),
            row.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor),
            row.heightAnchor.constraint(equalTo: scroll.frameLayoutGuide.heightAnchor),
            hide.trailingAnchor.constraint(equalTo: area.trailingAnchor, constant: -6),
            hide.centerYAnchor.constraint(equalTo: scroll.centerYAnchor),
        ])
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    private func key(_ title: String, _ label: String, action: @escaping () -> Void) -> UIButton {
        var config = UIButton.Configuration.gray()
        config.title = title.isEmpty ? nil : title
        config.baseForegroundColor = .label
        config.contentInsets = .init(top: 0, leading: 10, bottom: 0, trailing: 10)
        let button = UIButton(configuration: config, primaryAction: UIAction { _ in action() })
        button.accessibilityLabel = label
        button.heightAnchor.constraint(equalToConstant: 44).isActive = true
        button.widthAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        return button
    }

    private func tap(_ code: Int) { type([.init(code: code, modifiers: [])]) }

    private func toggle(_ code: Int) {
        if let i = held.firstIndex(of: code) { held.remove(at: i) } else { held.append(code) }
        refresh()
    }

    /// Sends the strokes, the first one together with the lit modifiers.
    func type(_ strokes: [AmigaTyper.Stroke]) {
        guard var first = strokes.first else { return }
        first.modifiers = held + first.modifiers
        AmigaTyper.shared.send([first] + strokes.dropFirst())
        releaseModifiers()
    }

    func releaseModifiers() {
        held = []
        refresh()
    }

    private func refresh() {
        for (code, button) in modifiers {
            let on = held.contains(code)
            button.configuration?.baseBackgroundColor = on ? .systemRed : nil
            button.configuration?.baseForegroundColor = on ? .white : .label
            button.accessibilityTraits = on ? [.button, .selected] : .button
        }
    }
}
