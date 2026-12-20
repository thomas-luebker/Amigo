// The side column iOS reserves on the iPhone Duo.
//
// Closed (both orientations) and open in landscape, the Duo keeps its
// camera, clock and bars in a column along one side instead of at the top
// and bottom, and insets the safe area by it (84 pt on the right). The
// picture stays out of that column, so it was plain black while Amigo's
// buttons sat on the picture. The HIG ("Designing for iPhone Duo") wants
// controls in exactly that place.
//
// Nothing here asks which device it is: one side inset clearly larger than
// the other is the column. Other iPhones in landscape inset both sides
// alike, iPads neither, and both keep the corner layout.

import SwiftUI
import UIKit

struct SideRail: Equatable {
    let edge: HorizontalEdge
    let width: CGFloat
    /// How much of the column the camera takes from the window's top, or
    /// from its bottom: closed in landscape it sits at the lower end.
    private(set) var top: CGFloat
    let bottom: CGFloat
    let windowSize: CGSize

    /// iOS centres its clock and the Live Activities 48 pt from the edge of
    /// the 84 pt column (measured on both displays, all postures that show
    /// them; no API reports it). The buttons share that axis.
    static let systemAxisOffset: CGFloat = 6

    /// Narrower than this and a 44 pt button does not fit.
    static let minimumWidth: CGFloat = 52

    init?(insets: UIEdgeInsets, occlusions: [CGRect], in size: CGSize) {
        if insets.right - insets.left >= Self.minimumWidth {
            edge = .trailing
            width = insets.right
        } else if insets.left - insets.right >= Self.minimumWidth {
            edge = .leading
            width = insets.left
        } else {
            return nil
        }
        windowSize = size
        let column = CGRect(x: edge == .trailing ? size.width - width : 0, y: 0,
                            width: width, height: size.height)
        let taken = occlusions.map { $0.intersection(column) }.filter { !$0.isEmpty }
        top = taken.filter { $0.midY < column.midY }.map(\.maxY).max() ?? 0
        bottom = taken.filter { $0.midY >= column.midY }.map { size.height - $0.minY }.max() ?? 0
    }

    /// Same column, but the system gave some of it back: it hid the clock
    /// and the Live Activities, or the last activity ended.
    func onlyFreesSpace(since old: SideRail) -> Bool {
        edge == old.edge && width == old.width && windowSize == old.windowSize
            && top <= old.top && bottom <= old.bottom
    }

    /// This column with the room at the top still taken as in `old`.
    func keepingTop(of old: SideRail) -> SideRail {
        var rail = self
        rail.top = old.top
        return rail
    }

    var edgeSet: Edge.Set { edge == .trailing ? .trailing : .leading }
    var horizontal: HorizontalAlignment { edge == .trailing ? .trailing : .leading }
}

/// Reads the column and the corner radii from SDL's window, the one the picture is laid out in.
/// The overlay window cannot be asked: it hides the status bar, and open in
/// landscape iOS then gives it the full width while the picture still
/// leaves the column free.
final class SideRailProbe: UIView {
    static func install(on scene: UIWindowScene, below overlay: UIWindow) {
        guard let host = scene.windows.first(where: { $0 !== overlay && $0.rootViewController?.view != nil })?
            .rootViewController?.view else { return }
        let probe = SideRailProbe(frame: host.bounds)
        probe.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        probe.isUserInteractionEnabled = false
        probe.isAccessibilityElement = false
        probe.backgroundColor = .clear
        if #available(iOS 26.0, *) {
            probe.cornerConfiguration = .corners(radius: .containerConcentric())
        }
        host.addSubview(probe)
        SystemKeyboard.install(in: host)
    }

    override func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        var occlusions: [CGRect] = []
        if #available(iOS 27.1, *) {
            occlusions = reservedRegions(kind: .occlusion).map(\.frame)
        }
        let rail = SideRail(insets: safeAreaInsets, occlusions: occlusions, in: bounds.size)
        if #available(iOS 26.0, *) {
            ipaduae_set_corner_radii(Float(effectiveRadius(corner: .topLeft)),
                                     Float(effectiveRadius(corner: .topRight)),
                                     Float(effectiveRadius(corner: .bottomLeft)),
                                     Float(effectiveRadius(corner: .bottomRight)))
        }
        // Not from inside a layout pass: this publishes to SwiftUI.
        DispatchQueue.main.async { OverlayState.shared.setSideRail(rail) }
    }
}

/// Where a quick-control cluster sits.
enum OverlayPlacement: Equatable {
    /// Its corner of the picture: iPad, other iPhones, the Duo open in portrait.
    case corner
    /// The strip at the top of the lower pane in tabletop posture.
    case strip
    /// The Duo's side column.
    case rail(SideRail)

    /// Prefix for interactiveRects keys. Each placement has its own ids so
    /// the old copy's onDisappear cannot remove the new copy's rect when
    /// the posture changes.
    var idPrefix: String {
        switch self {
        case .corner: return ""
        case .strip: return "tt-"
        case .rail: return "rail-"
        }
    }

    var rail: SideRail? {
        if case .rail(let rail) = self { return rail }
        return nil
    }
}

extension View {
    /// Centred on the column's axis, the one iOS uses for its clock.
    func railColumn(_ rail: SideRail) -> some View {
        frame(width: rail.width)
            .offset(x: rail.edge == .trailing ? -SideRail.systemAxisOffset : SideRail.systemAxisOffset)
    }
}

/// A row in the side column: the button centred in the column, its extra
/// buttons next to it over the picture. Sideways, because the column is too
/// short for them with the Duo closed in landscape.
struct RailRow<Main: View, Extras: View>: View {
    let rail: SideRail
    @ViewBuilder let main: Main
    @ViewBuilder let extras: Extras

    var body: some View {
        HStack(spacing: 4) {
            if rail.edge == .leading {
                main.railColumn(rail)
                extras
            } else {
                extras
                main.railColumn(rail)
            }
        }
    }
}

/// The round overlay button. The circle keeps the size it always had; the
/// touch target around it is the 44 pt the HIG asks for.
struct OverlayCircle: View {
    static let target: CGFloat = 44

    let icon: String
    let on: Bool
    var small = false

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: small ? 15 : 17, weight: .semibold))
            .foregroundStyle(.white.opacity(0.9))
            .frame(width: small ? 34 : 40, height: small ? 34 : 40)
            .background((on ? Color.red.opacity(0.7) : Color.black.opacity(0.35)), in: Circle())
            .overlay(Circle().strokeBorder(.white.opacity(0.15), lineWidth: 0.5))
            .frame(width: Self.target, height: Self.target)
            .contentShape(Rectangle())
    }
}

/// A button with a second action on a long press. The button still fires when
/// the finger lifts after a long press, so that tap is swallowed.
struct HoldButton<Label: View>: View {
    let action: () -> Void
    let hold: () -> Void
    @ViewBuilder let label: Label
    @State private var held = false

    init(action: @escaping () -> Void, hold: @escaping () -> Void,
         @ViewBuilder label: () -> Label) {
        self.action = action
        self.hold = hold
        self.label = label()
    }

    var body: some View {
        Button {
            if held { held = false } else { action() }
        } label: {
            label
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.45)
                // A new touch: forget a long press that ended off the button.
                .onChanged { _ in held = false }
                .onEnded { _ in
                    held = true
                    hold()
                }
        )
    }
}
