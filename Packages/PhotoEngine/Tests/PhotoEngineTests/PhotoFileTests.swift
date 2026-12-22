import CoreGraphics
import EditCore
import Foundation
import ImageIO
import Testing

@testable import PhotoEngine

@Test(arguments: PhotoFormat.allCases)
func photoOpensAndKeepsItsBytes(format: PhotoFormat) throws {
    let data = try encode(makePicture(width: 64, height: 48), as: format.typeIdentifier)

    let photo = try PhotoFile(data: data)

    #expect(photo.format == format)
    #expect(photo.originalData == data)
    #expect(photo.header.uprightWidth == 64)
    #expect(photo.header.uprightHeight == 48)
    #expect(photo.bitDepth == 8)
    #expect(!photo.hasHDRGainMap)
}

@Test func sixteenBitPNGKeepsItsBitDepth() throws {
    let picture = try makePicture(width: 32, height: 32, bitsPerComponent: 16)
    let data = try encode(picture, as: PhotoFormat.png.typeIdentifier)

    let photo = try PhotoFile(data: data)

    #expect(photo.bitDepth == 16)
}

@Test func sidewaysPhotoKnowsItsUprightSize() throws {
    let data = try makeJPEG(width: 64, height: 48, orientation: .left)

    let photo = try PhotoFile(data: data)

    #expect(photo.header.orientation == .left)
    #expect(photo.header.uprightWidth == 48)
    #expect(photo.header.uprightHeight == 64)
}

@Test func otherFileTypesAreRefused() throws {
    let gif = try encode(makePicture(width: 16, height: 16), as: "com.compuserve.gif")

    #expect(throws: UnreadablePhoto.self) { try PhotoFile(data: gif) }
    #expect(throws: UnreadablePhoto.self) { try PhotoFile(data: Data("no photo".utf8)) }
    #expect(throws: UnreadablePhoto.self) { try PhotoFile(data: Data()) }
}
