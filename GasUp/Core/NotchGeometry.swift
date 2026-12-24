import CoreGraphics
import Foundation

enum NotchGeometry {
    /// The notch's rectangle in screen coordinates, or nil when the screen has no notch.
    ///
    /// - Parameters:
    ///   - screenFrame: The screen's full frame.
    ///   - topInset: The screen's top safe-area inset, which is the notch height.
    ///   - leftAreaWidth: Width of the usable strip to the left of the notch.
    ///   - rightAreaWidth: Width of the usable strip to the right of the notch.
    ///   - padding: Extra width added on each side, to make the notch easier to hit.
    static func notchFrame(
        screenFrame: CGRect,
        topInset: CGFloat,
        leftAreaWidth: CGFloat?,
        rightAreaWidth: CGFloat?,
        padding: CGFloat = 0
    ) -> CGRect? {
        guard topInset > 0, let leftAreaWidth, let rightAreaWidth else {
            return nil
        }

        let notchWidth = screenFrame.width - leftAreaWidth - rightAreaWidth
        guard notchWidth > 0 else {
            return nil
        }

        return CGRect(
            x: screenFrame.minX + leftAreaWidth - padding,
            y: screenFrame.maxY - topInset,
            width: notchWidth + padding * 2,
            height: topInset
        )
    }
}
