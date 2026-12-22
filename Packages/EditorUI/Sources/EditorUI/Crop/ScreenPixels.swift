import EditCore
import SwiftUI

#if os(macOS)
    import AppKit
#endif

/// The size of the screen in pixels, for wallpapers.
///
/// On iPhone and iPad it is measured from the window, which fills the screen, and stands
/// upright, the way wallpapers are set. On a Mac it is the main display.
enum ScreenPixels {
    /// The screen's size, given the window's size in points and the points per pixel.
    static func size(window: CGSize, scale: CGFloat) -> PixelSize? {
        #if os(macOS)
            guard let screen = NSScreen.main else { return nil }
            let factor = screen.backingScaleFactor
            return PixelSize(
                width: Int((screen.frame.width * factor).rounded()),
                height: Int((screen.frame.height * factor).rounded()))
        #else
            guard window.width > 0, window.height > 0 else { return nil }
            let short = Int((min(window.width, window.height) * scale).rounded())
            let long = Int((max(window.width, window.height) * scale).rounded())
            return PixelSize(width: short, height: long)
        #endif
    }
}
