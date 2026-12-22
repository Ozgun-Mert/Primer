import CoreGraphics
import Foundation
import ImageIO
import Testing

@testable import PhotoEngine

@Test func uprightPhotoKeepsItsSize() throws {
    let photo = try makeJPEG(width: 40, height: 20, orientation: .up)

    let header = try #require(PhotoHeader(of: photo))

    #expect(header.orientation == .up)
    #expect(header.uprightWidth == 40)
    #expect(header.uprightHeight == 20)
}

@Test func photoTakenSidewaysSwapsWidthAndHeight() throws {
    let photo = try makeJPEG(width: 40, height: 20, orientation: .right)

    let header = try #require(PhotoHeader(of: photo))

    #expect(header.orientation == .right)
    #expect(header.uprightWidth == 20)
    #expect(header.uprightHeight == 40)
}

@Test func dataThatIsNoPhotoHasNoHeader() {
    #expect(PhotoHeader(of: Data("not a photo".utf8)) == nil)
    #expect(PhotoHeader(of: Data()) == nil)
}

private struct PictureNotMade: Error {}

/// A small computer-made JPEG with the given orientation in its details.
private func makeJPEG(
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
