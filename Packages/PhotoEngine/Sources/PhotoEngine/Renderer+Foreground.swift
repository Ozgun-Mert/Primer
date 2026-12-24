import CoreGraphics
import CoreImage
import EditCore
import Foundation
import ImageIO

/// The renderer's part of the background tools: Vision's mask of the people or the main
/// object, found once per photo, and fitted once to each size of picture that gets drawn.
extension Renderer {
    /// The foreground mask fitted to the picture, or nil when nothing stands out in the photo.
    func foregroundMask(
        of photo: Data, for picture: CIImage, orientation: CGImagePropertyOrientation
    ) -> CIImage? {
        guard let coarse = coarseForeground(of: photo) else { return nil }
        let key = ForegroundMasks.Key(
            width: Int(picture.extent.width), height: Int(picture.extent.height),
            orientation: orientation.rawValue)
        if let fitted = foregroundMasks.fitted[key] { return fitted }
        let fitted = ForegroundMask(context: context).fitted(
            coarse.picture, to: picture, orientation: orientation)
        foregroundMasks.fitted[key] = fitted
        return fitted
    }

    /// How much the upright photo at `position` belongs to the people or the main object,
    /// from 0 to 1, or nil when nothing stands out in the photo.
    public func foregroundShare(at position: Position, of photo: PhotoFile) -> Double? {
        guard let values = coarseForeground(of: photo.originalData)?.values else { return nil }
        let column = min(max(Int(position.x * Double(values.width)), 0), values.width - 1)
        let row = min(max(Int(position.y * Double(values.height)), 0), values.height - 1)
        return Double(values[x: column, y: row])
    }

    /// True when the photo has people or a main object that the background tools can keep.
    public func hasForeground(_ photo: PhotoFile) -> Bool {
        coarseForeground(of: photo.originalData) != nil
    }

    /// Keeps a photo that an edit uses as its background, under the name the recipe gives it.
    public func useBackgroundPhoto(_ photo: Data, named name: UUID) {
        backgroundPhotos[name] = photo
    }

    /// The chosen background photo, placed over the picture, or nil without one.
    func otherPhoto(
        for background: BackgroundEdit, covering picture: CIImage,
        _ orientation: CGImagePropertyOrientation
    ) -> CIImage? {
        guard case .photo(let name) = background.choice, let data = backgroundPhotos[name],
            let photo = CIImage(data: data, options: [.applyOrientationProperty: true])
        else { return nil }
        return BackgroundDrawing.placed(photo, covering: picture.extent, orientation: orientation)
    }

    /// How the background change reaches the HDR gain map, or nil when the background stays.
    func gainMapBackground(for recipe: EditRecipe, of photo: PhotoFile) -> GainMapBackground? {
        guard recipe.background.isVisible, recipe.allowsRetouching,
            let coarse = coarseForeground(of: photo.originalData)
        else { return nil }
        let stored = CIImage(cgImage: coarse.picture).oriented(photo.header.orientation.inverse)
        return GainMapBackground(
            mask: ForegroundMask(context: context).values(of: stored),
            blurShare: recipe.background.blurShare)
    }

    /// Vision's mask of the upright photo, asked for only once per photo.
    func coarseForeground(of photo: Data) -> CoarseForeground? {
        if foregroundMasks.photo != photo {
            let coarse = foregroundFinder.coarseMask(photo).flatMap(CoarseForeground.init)
            foregroundMasks = ForegroundMasks(photo: photo, coarse: coarse)
        }
        return foregroundMasks.coarse
    }
}

/// The foreground masks of one photo: Vision's coarse mask, and the mask fitted to each size
/// of picture that was drawn.
struct ForegroundMasks {
    struct Key: Hashable {
        let width: Int
        let height: Int
        let orientation: UInt32
    }

    var photo: Data?
    var coarse: CoarseForeground?
    var fitted: [Key: CIImage] = [:]
}

/// Vision's mask of the upright photo, as a picture and as numbers.
struct CoarseForeground {
    let picture: CGImage
    let values: GreyPicture

    /// Reads the mask's numbers, from the top row down.
    init?(_ picture: CGImage) {
        let (width, height) = (picture.width, picture.height)
        var bytes = [UInt8](repeating: 0, count: width * height)
        let drawn = bytes.withUnsafeMutableBytes { memory in
            let context = CGContext(
                data: memory.baseAddress, width: width, height: height, bitsPerComponent: 8,
                bytesPerRow: width, space: CGColorSpaceCreateDeviceGray(),
                bitmapInfo: CGImageAlphaInfo.none.rawValue)
            context?.draw(picture, in: CGRect(x: 0, y: 0, width: width, height: height))
            return context != nil
        }
        guard drawn else { return nil }
        self.picture = picture
        values = GreyPicture(width: width, height: height, values: bytes.map { Float($0) / 255 })
    }
}
