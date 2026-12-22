import CoreGraphics
import Foundation
import ImageIO

/// Thrown when a computer-made test picture can't be made.
struct PictureNotMade: Error {}

/// A small computer-made JPEG with the given orientation in its details.
func makeJPEG(
    width: Int, height: Int, orientation: CGImagePropertyOrientation
) throws -> Data {
    let picture = try makePicture(width: width, height: height)
    let details = [kCGImagePropertyOrientation: orientation.rawValue]
    return try encode(picture, as: "public.jpeg", details: details)
}

/// A computer-made picture with colour bands and a fine checker pattern, so that a lost
/// detail or a shifted colour shows up in the numbers.
func makePicture(width: Int, height: Int, bitsPerComponent: Int = 8) throws -> CGImage {
    let rgb = CGImageAlphaInfo.noneSkipLast.rawValue
    guard let colours = CGColorSpace(name: CGColorSpace.displayP3) else { throw PictureNotMade() }
    let context = CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: bitsPerComponent,
        bytesPerRow: 0,
        space: colours,
        bitmapInfo: rgb
    )
    guard let context else { throw PictureNotMade() }
    let bandWidth = max(width / 4, 1)
    let bands = [[0.9, 0.2, 0.1], [0.2, 0.7, 0.3], [0.1, 0.3, 0.9], [0.8, 0.8, 0.7]]
    for (index, band) in bands.enumerated() {
        context.setFillColor(red: band[0], green: band[1], blue: band[2], alpha: 1)
        context.fill(CGRect(x: index * bandWidth, y: 0, width: bandWidth, height: height))
    }
    context.setFillColor(red: 0.05, green: 0.05, blue: 0.05, alpha: 1)
    for x in stride(from: 0, to: width, by: 8) {
        for y in stride(from: 0, to: height / 2, by: 8) where (x + y) % 16 == 0 {
            context.fill(CGRect(x: x, y: y, width: 4, height: 4))
        }
    }
    guard let picture = context.makeImage() else { throw PictureNotMade() }
    return picture
}

/// Writes a picture as a file of the given type, with the given photo details.
func encode(
    _ picture: CGImage, as typeName: String, details: [CFString: Any] = [:]
) throws -> Data {
    let file = NSMutableData()
    guard
        let destination = CGImageDestinationCreateWithData(
            file as CFMutableData, typeName as CFString, 1, nil)
    else { throw PictureNotMade() }
    CGImageDestinationAddImage(destination, picture, details as CFDictionary)
    guard CGImageDestinationFinalize(destination) else { throw PictureNotMade() }
    return file as Data
}
