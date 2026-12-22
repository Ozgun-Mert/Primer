import EditCore
import Testing

@Test func shapeIsReducedToItsSmallestRatio() {
    let shape = CropShape(width: 1_080, height: 1_920)

    #expect(shape == CropShape(width: 9, height: 16))
    #expect(shape.turned == CropShape(width: 16, height: 9))
    #expect(!shape.isLandscape)
}

@Test func heightIsTheClosestWholePixel() {
    let story = CropShape(width: 9, height: 16)

    #expect(story.height(forWidth: 900) == 1_600)
    #expect(story.height(forWidth: 1_000) == 1_778)
}

@Test func pixelsSurviveTheTripThroughFractions() {
    var generator = SeededGenerator(seed: 11)
    for _ in 0..<1_000 {
        let photo = PixelSize(
            width: Int.random(in: 1...9_000, using: &generator),
            height: Int.random(in: 1...9_000, using: &generator))
        let width = Int.random(in: 1...photo.width, using: &generator)
        let height = Int.random(in: 1...photo.height, using: &generator)
        let rect = PixelRect(
            x: Int.random(in: 0...(photo.width - width), using: &generator),
            y: Int.random(in: 0...(photo.height - height), using: &generator),
            width: width, height: height)

        #expect(rect.area(on: photo).pixels(on: photo) == rect)
    }
}
