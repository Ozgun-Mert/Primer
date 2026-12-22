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

    static func file(from picture: CGImage, like photo: PhotoFile) throws -> Data {
        guard let source = CGImageSourceCreateWithData(photo.originalData as CFData, nil) else {
            throw UnreadablePhoto()
        }
        let file = NSMutableData()
        let typeName = photo.format.typeIdentifier as CFString
        let destination = CGImageDestinationCreateWithData(file as CFMutableData, typeName, 1, nil)
        guard let destination else { throw SavingFailed() }

        var details = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any] ?? [:]
        // The highest setting, because the photo is compressed once more. PNG ignores it.
        details[kCGImageDestinationLossyCompressionQuality] = 1.0
        CGImageDestinationAddImage(destination, picture, details as CFDictionary)
        // No tool moves pixels yet, so the original gain map still fits. Crop in milestone 3
        // has to cut it the same way.
        for type in gainMapTypes {
            if let gainMap = CGImageSourceCopyAuxiliaryDataInfoAtIndex(source, 0, type) {
                CGImageDestinationAddAuxiliaryDataInfo(destination, type, gainMap)
            }
        }
        guard CGImageDestinationFinalize(destination) else { throw SavingFailed() }
        return file as Data
    }

    /// True when the file has either kind of HDR gain map.
    static func hasGainMap(_ source: CGImageSource) -> Bool {
        gainMapTypes.contains { CGImageSourceCopyAuxiliaryDataInfoAtIndex(source, 0, $0) != nil }
    }
}
