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
