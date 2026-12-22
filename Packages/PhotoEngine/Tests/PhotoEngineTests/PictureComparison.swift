import CoreGraphics
import CoreImage
import Foundation
import ImageIO

/// The PSNR of two pictures in decibels: about 45 or more means nobody can see a difference,
/// and identical pictures give infinity.
func similarity(_ first: CGImage, _ second: CGImage) throws -> Double {
    let firstBytes = try rgbaBytes(of: first)
    let secondBytes = try rgbaBytes(of: second)
    guard firstBytes.count == secondBytes.count else { return 0 }
    var squaredError = 0.0
    var count = 0
    for index in firstBytes.indices where index % 4 != 3 {
        let difference = Double(firstBytes[index]) - Double(secondBytes[index])
        squaredError += difference * difference
        count += 1
    }
    guard squaredError > 0 else { return .infinity }
    return 10 * log10(255 * 255 / (squaredError / Double(count)))
}

/// The picture as 8-bit red, green, blue and unused bytes, in Display P3.
private func rgbaBytes(of picture: CGImage) throws -> [UInt8] {
    guard let colours = CGColorSpace(name: CGColorSpace.displayP3) else { throw PictureNotMade() }
    var bytes = [UInt8](repeating: 0, count: picture.width * picture.height * 4)
    let drawn = bytes.withUnsafeMutableBytes { buffer in
        let context = CGContext(
            data: buffer.baseAddress,
            width: picture.width,
            height: picture.height,
            bitsPerComponent: 8,
            bytesPerRow: picture.width * 4,
            space: colours,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        )
        context?.draw(picture, in: CGRect(x: 0, y: 0, width: picture.width, height: picture.height))
        return context != nil
    }
    guard drawn else { throw PictureNotMade() }
    return bytes
}

/// The date, place, camera and orientation that a file's details hold.
struct PhotoDetails: Equatable {
    var orientation: UInt32?
    var date: String?
    var latitude: Double?
    var longitude: Double?
    var camera: String?
}

func photoDetails(of file: Data) throws -> PhotoDetails {
    guard let source = CGImageSourceCreateWithData(file as CFData, nil),
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
    else { throw PictureNotMade() }
    let exif = properties[kCGImagePropertyExifDictionary] as? [CFString: Any]
    let gps = properties[kCGImagePropertyGPSDictionary] as? [CFString: Any]
    let tiff = properties[kCGImagePropertyTIFFDictionary] as? [CFString: Any]
    let make = tiff?[kCGImagePropertyTIFFMake] as? String ?? ""
    let model = tiff?[kCGImagePropertyTIFFModel] as? String ?? ""
    return PhotoDetails(
        orientation: properties[kCGImagePropertyOrientation] as? UInt32,
        date: exif?[kCGImagePropertyExifDateTimeOriginal] as? String,
        latitude: gps?[kCGImagePropertyGPSLatitude] as? Double,
        longitude: gps?[kCGImagePropertyGPSLongitude] as? Double,
        camera: make + " " + model
    )
}

/// A computer-made HEIC photo with an HDR gain map, written by Core Image.
func makeHEICWithGainMap() throws -> Data {
    let picture = CIImage(cgImage: try makePicture(width: 128, height: 96))
    let gainMap = CIImage(color: CIColor(red: 0.6, green: 0.6, blue: 0.6))
        .cropped(to: CGRect(x: 0, y: 0, width: 64, height: 48))
    guard let colours = CGColorSpace(name: CGColorSpace.displayP3),
        let file = CIContext().heifRepresentation(
            of: picture, format: .RGBA8, colorSpace: colours, options: [.hdrGainMapImage: gainMap])
    else { throw PictureNotMade() }
    return file
}
