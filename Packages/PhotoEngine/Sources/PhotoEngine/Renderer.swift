import CoreGraphics
import CoreImage
import EditCore
import Foundation
import ImageIO

/// Draws a photo from its original and the recipe, away from the screen.
///
/// Every step is drawn in 16-bit floating point and extended linear Display P3, which is wider
/// than any photo, so nothing is rounded away between steps. The preview may be small. The saved
/// photo is always drawn from the full-size original.
public actor Renderer {
    let context: CIContext

    /// Finds the people or the main object, for the background tools.
    let foregroundFinder: ForegroundFinder

    /// The foreground masks of the open photo, worked out once.
    var foregroundMasks = ForegroundMasks()

    /// The photos that edits use as their backgrounds, by the names the recipes give them.
    var backgroundPhotos: [UUID: Data] = [:]

    /// The picture after its removals, for each size drawn, because a removal takes long and
    /// the screen redraws often, such as while a slider moves.
    var removedPictures: [RemovalKey: CIImage] = [:]

    /// The last small upright copy, so that moving a slider doesn't decode the file again
    /// for every new position.
    private var lastPreviewPicture: PreviewPictureCopy?

    /// Creates a renderer with its own drawing context. Tests may pass a made-up foreground.
    public init(foregroundFinder: ForegroundFinder = .vision) {
        self.foregroundFinder = foregroundFinder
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
        guard let whole = previewPicture(of: photo, longestSide: longestSide) else { return nil }
        let size = PixelSize(width: whole.width, height: whole.height)
        let kept = recipe.crop.area?.pixels(on: size)
        let keptRect = kept.map { CGRect(x: $0.x, y: $0.y, width: $0.width, height: $0.height) }
        guard !recipe.changesNothing || keptRect != nil else { return whole }
        let picture = edited(
            CIImage(cgImage: whole), with: recipe, orientation: .up, photo: photo.originalData)
        // Core Image counts from the bottom left, the crop from the top left.
        let part = keptRect.map {
            CGRect(
                x: $0.minX, y: CGFloat(size.height) - $0.maxY, width: $0.width, height: $0.height)
        }
        let colours = CGColorSpace(name: CGColorSpace.displayP3)
        return context.createCGImage(
            picture, from: part ?? picture.extent, format: .RGBA8,
            colorSpace: colours ?? whole.colorSpace)
    }

    private func previewPicture(of photo: PhotoFile, longestSide: Int) -> CGImage? {
        if let last = lastPreviewPicture, last.side == longestSide,
            last.photo == photo.originalData
        {
            return last.picture
        }
        let picture = PreviewPicture.upright(of: photo.originalData, longestSide: longestSide)
        lastPreviewPicture = picture.map {
            PreviewPictureCopy(photo: photo.originalData, side: longestSide, picture: $0)
        }
        return picture
    }

    /// The finished file at full size, in the original's format or the given one, and with
    /// its photo details. Apple's Photos app may ask for a format of its own.
    public func finishedFile(
        of photo: PhotoFile, with recipe: EditRecipe, format: PhotoFormat? = nil
    ) throws -> Data {
        // With nothing changed, the original bytes are the best possible copy.
        guard !recipe.changesNothing || (format != nil && format != photo.format) else {
            return photo.originalData
        }
        let orientation = photo.header.orientation
        let geometry = PhotoEncoder.Geometry(
            storedTurn: TurnDrawing.storedTurn(recipe.turn, orientation: orientation),
            storedArea: recipe.crop.area.map { StoredArea.of($0, orientation: orientation) },
            pixelsPerInch: recipe.exactSize == nil ? nil : IDDocument.pixelsPerInch,
            background: gainMapBackground(for: recipe, of: photo))
        return try PhotoEncoder.file(
            from: fullSizePicture(of: photo, with: recipe), like: photo, geometry: geometry,
            format: format ?? photo.format)
    }

    /// The photo drawn at full size and cropped, still turned the way the camera stored it, in
    /// the original's colour space and bit depth.
    func fullSizePicture(of photo: PhotoFile, with recipe: EditRecipe) throws -> CGImage {
        // The orientation stays in the photo details, so the pixels keep the camera's order.
        let options: [CIImageOption: Any] = [.applyOrientationProperty: false]
        guard let original = CIImage(data: photo.originalData, options: options) else {
            throw UnreadablePhoto()
        }
        var picture = edited(
            original, with: recipe, orientation: photo.header.orientation,
            photo: photo.originalData)
        var drawnPart = kept(of: original.extent, by: recipe, photo: photo)
        if let size = storedExactSize(of: recipe, photo: photo) {
            picture = resized(picture.cropped(to: drawnPart), to: size)
            drawnPart = CGRect(x: 0, y: 0, width: size.width, height: size.height)
        }
        let colours = original.colorSpace ?? CGColorSpace(name: CGColorSpace.sRGB)
        let format: CIFormat = photo.bitDepth > 8 ? .RGBA16 : .RGBA8
        guard
            let colours,
            let drawn = context.createCGImage(
                picture, from: drawnPart, format: format, colorSpace: colours)
        else { throw SavingFailed() }
        return drawn
    }

    /// The part of the stored pixels that the crop keeps, in Core Image's coordinates, which
    /// start at the bottom left.
    private func kept(of extent: CGRect, by recipe: EditRecipe, photo: PhotoFile) -> CGRect {
        guard let area = recipe.crop.area else { return extent }
        let stored = StoredArea.of(area, orientation: photo.header.orientation)
        let size = PixelSize(width: Int(extent.width), height: Int(extent.height))
        let rect = stored.pixels(on: size)
        let bottom = size.height - rect.y - rect.height
        return CGRect(x: rect.x, y: bottom, width: rect.width, height: rect.height)
    }

    /// The exact size an ID photo must have, measured on the camera's stored pixels, which are
    /// turned sideways in some photos.
    private func storedExactSize(of recipe: EditRecipe, photo: PhotoFile) -> PixelSize? {
        guard let size = recipe.exactSize else { return nil }
        guard photo.header.orientation.isSideways else { return size }
        return PixelSize(width: size.height, height: size.width)
    }

    /// The picture scaled to exactly the given size, starting at the bottom left corner. Only
    /// ID photos are scaled, because authorities ask for an exact size.
    private func resized(_ picture: CIImage, to size: PixelSize) -> CIImage {
        let extent = picture.extent
        let scaleY = Double(size.height) / extent.height
        let scaleX = Double(size.width) / extent.width
        // Repeating the edge pixels outward keeps the borders from fading while scaling.
        return picture.clampedToExtent()
            .transformed(by: CGAffineTransform(translationX: -extent.minX, y: -extent.minY))
            .applyingFilter(
                "CILanczosScaleTransform",
                parameters: [kCIInputScaleKey: scaleY, kCIInputAspectRatioKey: scaleX / scaleY]
            )
            .cropped(to: CGRect(x: 0, y: 0, width: size.width, height: size.height))
    }

    /// The recipe's edits, in the order from docs/ARCHITECTURE.md, section 3. The crop comes
    /// after, when the picture is drawn. `orientation` says how this picture's pixels are turned
    /// from the upright photo that the recipe measures on.
    private func edited(
        _ picture: CIImage, with recipe: EditRecipe, orientation: CGImagePropertyOrientation,
        photo: Data
    ) -> CIImage {
        var picture = picture
        if !recipe.removals.isEmpty {
            picture = removing(recipe.removals, from: picture, orientation: orientation)
        }
        if recipe.retouch.isVisible && recipe.allowsRetouching {
            picture = RetouchDrawing(context: context).applying(
                recipe.retouch, to: picture, upright: uprightSize(of: picture, orientation),
                orientation: orientation)
        }
        if recipe.makeup.isVisible && recipe.allowsRetouching {
            picture = MakeupDrawing(context: context).applying(
                recipe.makeup, to: picture, upright: uprightSize(of: picture, orientation),
                orientation: orientation)
        }
        if recipe.background.isVisible && recipe.allowsRetouching,
            let mask = foregroundMask(of: photo, for: picture, orientation: orientation)
        {
            picture = BackgroundDrawing.applying(
                recipe.background, to: picture, mask: mask,
                otherPhoto: otherPhoto(for: recipe.background, covering: picture, orientation))
        }
        picture = LightDrawing.applying(recipe.combinedLight, to: picture)
        if let filter = recipe.filter {
            picture = LightDrawing.applying(filter, to: picture)
        }
        let turn = TurnDrawing.storedTurn(recipe.turn, orientation: orientation)
        let turned = TurnDrawing.turning(picture, by: turn)
        guard recipe.crop.fillsBackground else { return turned }
        // The mask is fitted to the picture before it turns, then turns with it.
        let mask = foregroundMask(of: photo, for: picture, orientation: orientation)
        return BackgroundFill.extended(turned, mask: mask.map { TurnDrawing.turning($0, by: turn) })
    }

    /// The size of the upright photo, for a picture whose pixels are turned by `orientation`.
    func uprightSize(
        of picture: CIImage, _ orientation: CGImagePropertyOrientation
    ) -> PixelSize {
        let (width, height) = (Int(picture.extent.width), Int(picture.extent.height))
        return orientation.isSideways
            ? PixelSize(width: height, height: width) : PixelSize(width: width, height: height)
    }
}

/// A small upright copy of a photo, with the file and size it was made from.
private struct PreviewPictureCopy {
    let photo: Data
    let side: Int
    let picture: CGImage
}
