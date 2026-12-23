import CoreGraphics
import EditCore
import Foundation
import ImageIO

@testable import PhotoEngine

// The skin colour is shade 7 of the Monk Skin Tone Scale by Ellis Monk, skintone.google,
// used under CC BY 4.0.
let faceSkin: [UInt8] = [0x82, 0x5C, 0x43]
let faceLips: [UInt8] = [0x8A, 0x4A, 0x48]
let faceTeeth: [UInt8] = [0xEE, 0xEA, 0xE0]
let spotColour: [UInt8] = [0x4A, 0x2A, 0x20]

/// The colour of the computer-made face at a point of the upright picture, as shares of its
/// width and height.
private func faceColour(x: Double, y: Double, spot: Position?) -> [UInt8] {
    if let spot, (x - spot.x) * (x - spot.x) * 9 / 16 + (y - spot.y) * (y - spot.y) < 0.004 * 0.004
    {
        return spotColour
    }
    func inside(_ width: Double, _ height: Double) -> Bool {
        let (dx, dy) = ((x - 0.5) / width, (y - 0.55) / height)
        return dx * dx + dy * dy <= 1
    }
    if inside(0.04, 0.0069) { return faceTeeth }
    return inside(0.06, 0.0244) ? faceLips : faceSkin
}

/// A PNG of the computer-made face, 300 by 400 pixels upright, with a dark spot if asked,
/// stored turned by `orientation`.
func facePhoto(
    orientation: CGImagePropertyOrientation, spot: Position? = nil
) throws -> PhotoFile {
    let (width, height) = orientation.isSideways ? (400, 300) : (300, 400)
    var bytes: [UInt8] = []
    for row in 0..<height {
        for column in 0..<width {
            let stored = Position(
                x: (Double(column) + 0.5) / Double(width), y: (Double(row) + 0.5) / Double(height))
            let upright = uprightPosition(of: stored, orientation: orientation)
            bytes += faceColour(x: upright.x, y: upright.y, spot: spot) + [255]
        }
    }
    guard let colours = CGColorSpace(name: CGColorSpace.sRGB),
        let provider = CGDataProvider(data: Data(bytes) as CFData),
        let picture = CGImage(
            width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
            bytesPerRow: width * 4, space: colours,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    else { throw PictureNotMade() }
    let details = [kCGImagePropertyOrientation: orientation.rawValue]
    return try PhotoFile(
        data: encode(picture, as: PhotoFormat.png.typeIdentifier, details: details))
}

/// The point of the upright photo that a stored pixel shows, found by trying the way back.
private func uprightPosition(
    of stored: Position, orientation: CGImagePropertyOrientation
) -> Position {
    for candidate in [
        Position(x: stored.x, y: stored.y), Position(x: 1 - stored.x, y: stored.y),
        Position(x: stored.x, y: 1 - stored.y), Position(x: 1 - stored.x, y: 1 - stored.y),
        Position(x: stored.y, y: stored.x), Position(x: 1 - stored.y, y: stored.x),
        Position(x: stored.y, y: 1 - stored.x), Position(x: 1 - stored.y, y: 1 - stored.x),
    ] {
        let back = StoredArea.of(
            Area(x: candidate.x, y: candidate.y, width: 0, height: 0), orientation: orientation)
        if abs(back.x - stored.x) < 1e-9 && abs(back.y - stored.y) < 1e-9 { return candidate }
    }
    return stored
}
