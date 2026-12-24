import CoreGraphics
import Foundation

struct Layout {
    let width: CGFloat
    let rightArea: CGFloat?
    var available: CGFloat { rightArea ?? width }
    // Oversized items can be discarded by the system menu bar.
    var spacer: CGFloat { max(40, min(4980, floor(available) - 38)) }
}

extension Layout {
    static func adjacentLeft(_ candidate: CGRect, of arrow: CGRect) -> Bool {
        let gap = arrow.minX - candidate.maxX
        return candidate.width > 0 && arrow.width > 0 &&
            abs(candidate.midY - arrow.midY) <= 2 && (-1...4).contains(gap)
    }
}
