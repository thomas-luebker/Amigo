import CoreGraphics

struct FoldLayout: Equatable {
    enum Posture: String {
        case tabletop, book
    }

    let posture: Posture
    let crease: CGRect
    let window: CGRect

    init?(division: CGRect, in window: CGRect) {
        let crease = division.intersection(window)
        guard !crease.isEmpty else { return nil }
        if division.width > division.height,
           crease.minY > window.minY, crease.maxY < window.maxY {
            posture = .tabletop
        } else if division.height > division.width,
                  crease.minX > window.minX, crease.maxX < window.maxX {
            posture = .book
        } else {
            return nil
        }
        self.crease = crease
        self.window = window
    }

    var bottomInset: CGFloat {
        posture == .tabletop ? (window.maxY - crease.minY) / window.height : 0
    }

    var rightInset: CGFloat {
        posture == .book ? (window.maxX - crease.minX) / window.width : 0
    }

    func inputPane(in safeArea: CGRect) -> CGRect {
        switch posture {
        case .tabletop:
            let top = min(safeArea.maxY, max(safeArea.minY, crease.maxY))
            return CGRect(x: safeArea.minX, y: top, width: safeArea.width,
                          height: safeArea.maxY - top)
        case .book:
            let left = min(safeArea.maxX, max(safeArea.minX, crease.maxX))
            return CGRect(x: left, y: safeArea.minY, width: safeArea.maxX - left,
                          height: safeArea.height)
        }
    }
}
