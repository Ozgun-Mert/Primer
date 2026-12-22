import EditCore
import Foundation
import ImageIO

/// A photo exactly as the user picked it. The bytes are kept unchanged, so nothing is lost
/// before saving, and an unchanged photo can be saved as a byte-for-byte copy.
public struct PhotoFile: Sendable {
    /// The file exactly as it came from Photos or the Files app.
    public let originalData: Data

    /// HEIC, JPEG or PNG. The saved photo keeps it.
    public let format: PhotoFormat

    /// Which way the photo is turned, and its upright size.
    public let header: PhotoHeader

    /// The number of bits for each colour, such as 8, 10 or 16. The saved photo keeps it.
    public let bitDepth: Int

    /// True when the photo has Apple's HDR gain map, which the saved photo must keep.
    public let hasHDRGainMap: Bool

    /// Opens a photo file. Throws `UnreadablePhoto` for anything but HEIC, JPEG and PNG.
    public init(data: Data) throws {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
            let typeName = CGImageSourceGetType(source) as String?,
            let format = PhotoFormat(typeIdentifier: typeName),
            let header = PhotoHeader(of: data)
        else { throw UnreadablePhoto() }
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let gainMap = CGImageSourceCopyAuxiliaryDataInfoAtIndex(
            source, 0, kCGImageAuxiliaryDataTypeHDRGainMap)
        originalData = data
        self.format = format
        self.header = header
        bitDepth = properties?[kCGImagePropertyDepth] as? Int ?? 8
        hasHDRGainMap = gainMap != nil
    }
}
