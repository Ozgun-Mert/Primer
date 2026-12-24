import CoreGraphics
import EditCore
import Foundation
import ImageIO

/// Writes a drawn picture as a file like the original: the same format, the highest quality,
/// and every photo detail, such as date, place, camera, orientation and HDR gain map.
enum PhotoEncoder {
    /// Apple's two kinds of HDR gain map. Newer iPhones write the second, the ISO standard.
    // Computed each time, because Core Foundation's strings may not be shared between threads.
    private static var gainMapTypes: [CFString] {
        [kCGImageAuxiliaryDataTypeHDRGainMap, kCGImageAuxiliaryDataTypeISOGainMap]
    }

    /// How the picture's pixels differ from the original's, so the gain map can follow.
    struct Geometry {
        /// The turn that levels the horizon, measured on the camera's stored pixels.
        var storedTurn = 0.0

        /// The cropped part of the camera's stored pixels, or nil for all of them.
        var storedArea: Area?

        /// Set for ID photos, so that they print at their exact size.
        var pixelsPerInch: Double?

        /// Set when the background changed, so the gain map's background changes too.
        var background: GainMapBackground?

        /// True when the gain map must be changed, turned, cut or resized.
        var changesGainMap: Bool {
            storedTurn != 0 || storedArea != nil || background != nil
        }
    }

    /// Writes the picture like the original, in the given format, with its gain map changed
    /// the same way.
    static func file(
        from picture: CGImage, like photo: PhotoFile, geometry: Geometry, format: PhotoFormat
    ) throws -> Data {
        guard let source = CGImageSourceCreateWithData(photo.originalData as CFData, nil) else {
            throw UnreadablePhoto()
        }
        let file = NSMutableData()
        let typeName = format.typeIdentifier as CFString
        let destination = CGImageDestinationCreateWithData(file as CFMutableData, typeName, 1, nil)
        guard let destination else { throw SavingFailed() }

        var details = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] ?? [:]
        // The highest setting, because the photo is compressed once more. PNG ignores it.
        details[kCGImageDestinationLossyCompressionQuality] = 1.0
        details[kCGImagePropertyExifDictionary] = exif(of: details, sizedLike: picture)
        if let pixelsPerInch = geometry.pixelsPerInch {
            details[kCGImagePropertyDPIWidth] = pixelsPerInch
            details[kCGImagePropertyDPIHeight] = pixelsPerInch
        }
        CGImageDestinationAddImage(destination, picture, details as CFDictionary)
        for type in gainMapTypes {
            guard let gainMap = CGImageSourceCopyAuxiliaryDataInfoAtIndex(source, 0, type)
            else { continue }
            let area = geometry.storedArea ?? Area(x: 0, y: 0, width: 1, height: 1)
            let fitting =
                geometry.changesGainMap
                ? GainMapCrop.fitted(
                    gainMap, turn: geometry.storedTurn, area: area,
                    scale: scale(of: picture, from: area, of: source),
                    background: geometry.background)
                : gainMap
            if let fitting {
                CGImageDestinationAddAuxiliaryDataInfo(destination, type, fitting)
            }
        }
        guard CGImageDestinationFinalize(destination) else { throw SavingFailed() }
        return file as Data
    }

    /// How much the cropped part was enlarged or made smaller, which only ID photos are.
    private static func scale(of picture: CGImage, from stored: Area, of source: CGImageSource)
        -> CGSize
    {
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let width = properties?[kCGImagePropertyPixelWidth] as? Int ?? picture.width
        let height = properties?[kCGImagePropertyPixelHeight] as? Int ?? picture.height
        return CGSize(
            width: Double(picture.width) / (stored.width * Double(width)),
            height: Double(picture.height) / (stored.height * Double(height)))
    }

    /// The camera details with the picture's own size, which changes when it is cropped.
    private static func exif(of details: [CFString: Any], sizedLike picture: CGImage) -> Any? {
        guard var exif = details[kCGImagePropertyExifDictionary] as? [CFString: Any] else {
            return details[kCGImagePropertyExifDictionary]
        }
        if exif[kCGImagePropertyExifPixelXDimension] != nil {
            exif[kCGImagePropertyExifPixelXDimension] = picture.width
            exif[kCGImagePropertyExifPixelYDimension] = picture.height
        }
        return exif
    }

    /// True when the file has either kind of HDR gain map.
    static func hasGainMap(_ source: CGImageSource) -> Bool {
        gainMapTypes.contains { CGImageSourceCopyAuxiliaryDataInfoAtIndex(source, 0, $0) != nil }
    }
}
