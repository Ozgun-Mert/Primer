import CoreGraphics
import CoreImage
import EditCore
import Foundation
import ImageIO
import Testing

@testable import PhotoEngine

/// Task 7.2: a blurred background gets no glowing outline around the person.
struct BackgroundDrawingTests {
    static let width = 400
    static let height = 300
    static let radius = 90.0

    /// A disc of one grey on a background of another, in sRGB.
    static func picture(person: Double, background: Double) throws -> CIImage {
        let colours = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let context = try #require(
            CGContext(
                data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                space: colours, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        context.setFillColor(red: background, green: background, blue: background, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.setFillColor(red: person, green: person, blue: person, alpha: 1)
        context.fillEllipse(
            in: CGRect(
                x: Double(width) / 2 - radius, y: Double(height) / 2 - radius,
                width: 2 * radius, height: 2 * radius))
        return CIImage(cgImage: try #require(context.makeImage()))
    }

    /// The mask that covers the disc exactly, as the fitted mask would.
    static func mask() -> CIImage {
        var values = [Float]()
        for row in 0..<height {
            for column in 0..<width {
                let distance = hypot(
                    Double(column) + 0.5 - Double(width) / 2,
                    Double(row) + 0.5 - Double(height) / 2)
                values.append(Float(min(max(radius - distance + 0.5, 0), 1)))
            }
        }
        return CIImage(
            bitmapData: values.withUnsafeBytes { Data($0) }, bytesPerRow: width * 4,
            size: CGSize(width: width, height: height), format: .Lf, colorSpace: nil)
    }

    /// The grey of each pixel in the middle row, from 0 to 255.
    static func middleRow(of picture: CIImage) throws -> [Int] {
        try middleRowColours(of: picture).map { $0[1] }
    }

    /// Red, green and blue of each pixel in the middle row, each from 0 to 255.
    static func middleRowColours(of picture: CIImage) throws -> [[Int]] {
        let colours = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let drawn = try #require(
            CIContext().createCGImage(
                picture, from: picture.extent, format: .RGBA8, colorSpace: colours))
        let bytes = try rgbaBytes(of: drawn)
        let row = height / 2
        return (0..<width).map { column in
            (0..<3).map { Int(bytes[(row * width + column) * 4 + $0]) }
        }
    }

    static func blur() -> BackgroundEdit {
        var edit = BackgroundEdit(choice: .blur)
        edit.blurStrength = 1
        return edit
    }

    @Test(arguments: [(0.95, 0.08), (0.08, 0.95)])
    func blurLeavesNoOutline(person: Double, background: Double) throws {
        let picture = try Self.picture(person: person, background: background)
        let before = try Self.middleRow(of: picture)
        let blurred = try Self.middleRow(
            of: BackgroundDrawing.applying(
                Self.blur(), to: picture, mask: Self.mask(), otherPhoto: nil))
        let edge = Self.width / 2 + Int(Self.radius)
        for column in (edge + 2)..<(edge + 30) {
            #expect(
                abs(blurred[column] - before[column]) <= 6,
                "Column \(column) changed from \(before[column]) to \(blurred[column])")
        }
        #expect(blurred[Self.width / 2] == before[Self.width / 2], "The person stays as it was")
    }

    @Test func plainBlurWouldGlow() throws {
        // The test can see an outline: blurring without taking the person out first shows one.
        let picture = try Self.picture(person: 0.95, background: 0.08)
        let before = try Self.middleRow(of: picture)
        let side = Double(Self.width) * BackgroundEdit.largestBlurShare
        let plain = BackgroundDrawing.person(
            of: picture, mask: Self.mask(), over: BackgroundDrawing.blurred(picture, sigma: side))
        let after = try Self.middleRow(of: plain)
        let edge = Self.width / 2 + Int(Self.radius)
        #expect(after[edge + 3] - before[edge + 3] > 30)
    }

    @Test func emptiedBackgroundHasNoPerson() throws {
        let picture = try Self.picture(person: 0.95, background: 0.08)
        let before = try Self.middleRow(of: picture)
        let emptied = try Self.middleRow(of: BackgroundDrawing.emptied(picture, mask: Self.mask()))
        #expect(abs(emptied[Self.width / 2] - before[5]) <= 6)
    }
}

/// Task 7.3: a plain colour or another photo goes behind the person, with clean edges.
struct BackgroundReplacingTests {
    @Test func plainColourFillsTheBackground() throws {
        let picture = try BackgroundDrawingTests.picture(person: 0.95, background: 0.08)
        let edit = BackgroundEdit(choice: .colour(.skyBlue))
        let changed = BackgroundDrawing.applying(
            edit, to: picture, mask: BackgroundDrawingTests.mask(), otherPhoto: nil)
        let before = try BackgroundDrawingTests.middleRowColours(of: picture)
        let after = try BackgroundDrawingTests.middleRowColours(of: changed)
        // The same colour drawn alone, read the same way.
        let plain = BackgroundDrawing.plain(
            BackgroundColour.skyBlue.colour, covering: picture.extent)
        let blue = try BackgroundDrawingTests.middleRowColours(of: plain)[3]
        for (index, value) in after[3].enumerated() {
            #expect(abs(value - blue[index]) <= 2, "The background is sky blue")
        }
        let middle = BackgroundDrawingTests.width / 2
        #expect(after[middle] == before[middle], "The person stays as it was")
    }

    @Test func edgeKeepsNoSeamOfTheOldBackground() throws {
        // A white person on black, moved onto white: no dark ring may stay around the person.
        // Without the person's own colours along the edge, its pixels would come out near 200.
        let picture = try BackgroundDrawingTests.picture(person: 1, background: 0)
        let edit = BackgroundEdit(choice: .colour(.white))
        let changed = BackgroundDrawing.applying(
            edit, to: picture, mask: BackgroundDrawingTests.mask(), otherPhoto: nil)
        let row = try BackgroundDrawingTests.middleRow(of: changed)
        let edge = BackgroundDrawingTests.width / 2 + Int(BackgroundDrawingTests.radius)
        for column in (edge - 4)...(edge + 4) {
            #expect(row[column] >= 230, "Column \(column) is \(row[column])")
        }
    }

    @Test(arguments: [CGImagePropertyOrientation.up, .right, .left])
    func otherPhotoFillsThePicture(orientation: CGImagePropertyOrientation) throws {
        let other = CIImage(color: CIColor(red: 0, green: 1, blue: 0))
            .cropped(to: CGRect(x: 0, y: 0, width: 50, height: 200))
        let extent = CGRect(x: 0, y: 0, width: 400, height: 300)
        let placed = BackgroundDrawing.placed(other, covering: extent, orientation: orientation)
        #expect(placed.extent == extent)
    }
}

@Test func replacedBackgroundLosesItsGainMapBoost() {
    let map = gainMap(values: Array(repeating: 200, count: 8 * 4))
    let mask = GreyPicture(
        width: 8, height: 4, values: (0..<32).map { $0 % 8 < 4 ? 1 : 0 })
    let changed = map.changing(GainMapBackground(mask: mask, blurShare: nil), channels: 1)
    for index in 0..<32 {
        let expected: UInt8 = index % 8 < 4 ? 200 : 0
        #expect(changed.bytes[(index / 8) * 16 + index % 8] == expected)
    }
}

@Test func blurredBackgroundSpreadsItsGainMapHighlights() {
    // One bright highlight in the background of an even gain map.
    var values = [UInt8](repeating: 50, count: 16 * 16)
    values[8 * 16 + 12] = 250
    let mask = GreyPicture(width: 16, height: 16, values: (0..<256).map { $0 % 16 < 4 ? 1 : 0 })
    let map = gainMap(values: values, width: 16, height: 16)
    let changed = map.changing(GainMapBackground(mask: mask, blurShare: 0.1), channels: 1)
    #expect(changed.bytes[8 * 16 + 12] < 150, "The highlight is spread out")
    #expect(changed.bytes[0] == 50, "The person keeps its brightness")
}

/// A one-channel 8-bit gain map, padded like Apple's.
private func gainMap(values: [UInt8], width: Int = 8, height: Int = 4) -> GainMapPixels {
    var bytes = Data()
    for row in 0..<height {
        bytes.append(contentsOf: values[(row * width)..<((row + 1) * width)])
        bytes.append(Data(count: 16 - width % 16 == 16 ? 0 : 16 - width % 16))
    }
    let rowLength = (width + 15) / 16 * 16
    return GainMapPixels(
        bytes: bytes, width: width, height: height, bytesPerRow: rowLength, bytesPerPixel: 1)
}
