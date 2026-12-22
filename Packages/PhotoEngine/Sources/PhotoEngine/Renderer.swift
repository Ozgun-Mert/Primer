import CoreGraphics
import CoreImage
import EditCore
import Foundation

/// Draws a photo from its original and the recipe, away from the screen.
///
/// Every step is drawn in 16-bit floating point and extended linear Display P3, which is wider
/// than any photo, so nothing is rounded away between steps. The preview may be small. The saved
/// photo is always drawn from the full-size original.
public actor Renderer {
    private let context: CIContext

    /// Creates a renderer with its own drawing context.
    public init() {
        var options: [CIContextOption: Any] = [.workingFormat: CIFormat.RGBAh]
        if let wideColours = CGColorSpace(name: CGColorSpace.extendedLinearDisplayP3) {
            options[.workingColorSpace] = wideColours
        }
        context = CIContext(options: options)
    }

    /// The upright photo drawn with the recipe, with its longest side at most `longestSide`.
    public func preview(
        of photo: PhotoFile, with recipe: EditRecipe, longestSide: Int
    ) -> CGImage? {
        // No tool changes pixels yet. Each tool adds its step to `edited` in its own milestone,
        // and then the preview is drawn through it too.
        PreviewPicture.upright(of: photo.originalData, longestSide: longestSide)
    }

    /// The finished file at full size, in the original's format and with its photo details.
    public func finishedFile(of photo: PhotoFile, with recipe: EditRecipe) throws -> Data {
        // With nothing changed, the original bytes are the best possible copy.
        guard recipe != EditRecipe() else { return photo.originalData }
        return try PhotoEncoder.file(from: fullSizePicture(of: photo, with: recipe), like: photo)
    }

    /// The photo drawn at full size, still turned the way the camera stored it, in the
    /// original's colour space and bit depth.
    func fullSizePicture(of photo: PhotoFile, with recipe: EditRecipe) throws -> CGImage {
        // The orientation stays in the photo details, so the pixels keep the camera's order.
        let options: [CIImageOption: Any] = [.applyOrientationProperty: false]
        guard let original = CIImage(data: photo.originalData, options: options) else {
            throw UnreadablePhoto()
        }
        let picture = edited(original, with: recipe)
        let colours = original.colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB)
        let format: CIFormat = photo.bitDepth > 8 ? .RGBA16 : .RGBA8
        guard
            let colours,
            let drawn = context.createCGImage(
                picture, from: original.extent, format: format, colorSpace: colours)
        else { throw SavingFailed() }
        return drawn
    }

    /// The recipe's edits, in the order from docs/ARCHITECTURE.md, section 3.
    private func edited(_ original: CIImage, with recipe: EditRecipe) -> CIImage {
        // Light is drawn from task 4.2 on, and every later tool adds its step here.
        original
    }
}
