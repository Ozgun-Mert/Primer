import CoreGraphics
import EditCore
import Testing

@testable import PhotoEngine

@Test func visionBottomLeftIsTheBottomLeftOfThePhoto() {
    let position = VisionPosition.photoPosition(
        of: CGPoint(x: 0, y: 0), within: VisionPosition.wholePhoto)

    #expect(position == Position(x: 0, y: 1))
}

@Test func visionTopRightIsTheTopRightOfThePhoto() {
    let position = VisionPosition.photoPosition(
        of: CGPoint(x: 1, y: 1), within: VisionPosition.wholePhoto)

    #expect(position == Position(x: 1, y: 0))
}

@Test func facePointIsMeasuredInsideTheFaceBox() {
    // Vision's box starts 0.6 from the bottom, so its top edge is 0.2 from the top of the photo.
    let faceBox = CGRect(x: 0.2, y: 0.6, width: 0.4, height: 0.2)

    let middle = VisionPosition.photoPosition(of: CGPoint(x: 0.5, y: 0.5), within: faceBox)
    let topLeft = VisionPosition.photoPosition(of: CGPoint(x: 0, y: 1), within: faceBox)

    #expect(isClose(middle, Position(x: 0.4, y: 0.3)))
    #expect(isClose(topLeft, Position(x: 0.2, y: 0.2)))
}

@Test func visionRectangleBecomesAnAreaFromTheTopLeft() {
    let area = VisionPosition.photoArea(of: CGRect(x: 0.1, y: 0.7, width: 0.3, height: 0.2))

    #expect(isClose(area.x, 0.1))
    #expect(isClose(area.y, 0.1))
    #expect(isClose(area.width, 0.3))
    #expect(isClose(area.height, 0.2))
}

@Test func faceBoxAndItsTopLeftPointAgree() {
    let faceBox = CGRect(x: 0.25, y: 0.35, width: 0.3, height: 0.4)

    let area = VisionPosition.photoArea(of: faceBox)
    let corner = VisionPosition.photoPosition(of: CGPoint(x: 0, y: 1), within: faceBox)

    #expect(isClose(corner, Position(x: area.x, y: area.y)))
}

@Test func randomRectanglesKeepTheirSizeAndStayInThePhoto() {
    var generator = SystemRandomNumberGenerator()
    for _ in 0..<10_000 {
        let width = Double.random(in: 0...1, using: &generator)
        let height = Double.random(in: 0...1, using: &generator)
        let rectangle = CGRect(
            x: Double.random(in: 0...(1 - width), using: &generator),
            y: Double.random(in: 0...(1 - height), using: &generator),
            width: width,
            height: height
        )

        let area = VisionPosition.photoArea(of: rectangle)

        #expect(isClose(area.width, width) && isClose(area.height, height))
        #expect(area.x >= 0 && area.y >= -1e-12 && area.x + area.width <= 1 + 1e-12)
        #expect(isClose(area.y + area.height, 1 - rectangle.minY))
    }
}

/// Fractions computed in two ways may differ in the last digits.
private func isClose(_ first: Double, _ second: Double) -> Bool {
    abs(first - second) < 1e-12
}

private func isClose(_ first: Position, _ second: Position) -> Bool {
    isClose(first.x, second.x) && isClose(first.y, second.y)
}
