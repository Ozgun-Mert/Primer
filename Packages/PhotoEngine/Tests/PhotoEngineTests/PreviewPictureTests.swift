import CoreGraphics
import Foundation
import ImageIO
import Testing

@testable import PhotoEngine

@Test func previewOfASidewaysPhotoIsUpright() throws {
    let photo = try makeJPEG(width: 40, height: 20, orientation: .right)

    let preview = try #require(PreviewPicture.upright(of: photo, longestSide: 100))

    #expect(preview.width == 20)
    #expect(preview.height == 40)
}

@Test func previewIsNoLargerThanAsked() throws {
    let photo = try makeJPEG(width: 400, height: 200, orientation: .up)

    let preview = try #require(PreviewPicture.upright(of: photo, longestSide: 100))

    #expect(preview.width == 100)
    #expect(preview.height == 50)
}

@Test func dataThatIsNoPhotoHasNoPreview() {
    #expect(PreviewPicture.upright(of: Data("not a photo".utf8), longestSide: 100) == nil)
}
