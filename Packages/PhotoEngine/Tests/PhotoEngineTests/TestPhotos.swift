import CoreGraphics
import Foundation
import ImageIO

/// Thrown when a computer-made test picture can't be made.
struct PictureNotMade: Error {}

/// A small computer-made JPEG with the given orientation in its details.
func makeJPEG(
    width: Int, height: Int, orientation: CGImagePropertyOrientation
) throws -> Data {
    let rgb = CGImageAlphaInfo.noneSkipLast.rawValue
    guard let colours = CGColorSpace(name: CGColorSpace.sRGB) else { throw PictureNotMade() }
    let context = CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: colours,
        bitmapInfo: rgb
    )
    guard let picture = context?.makeImage() else { throw PictureNotMade() }

    let file = NSMutableData()
    let jpeg = "public.jpeg" as CFString
    guard let destination = CGImageDestinationCreateWithData(file as CFMutableData, jpeg, 1, nil)
    else { throw PictureNotMade() }
    let details = [kCGImagePropertyOrientation: orientation.rawValue] as CFDictionary
    CGImageDestinationAddImage(destination, picture, details)
    guard CGImageDestinationFinalize(destination) else { throw PictureNotMade() }
    return file as Data
}
