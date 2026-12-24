import Foundation
import Testing

@testable import EditCore

/// Task 7.1: the edges of a coarse mask fit the photo's edges to within two pixels.
struct MaskEdgesTests {
    /// The size of the made-up photos, in pixels. Vision's mask is about a sixth of this.
    static let side = 600

    /// The radius of the made-up person, a disc in the middle.
    static let personRadius = 180.0

    /// A photo's brightness with a disc in the middle, with a little noise like a camera's.
    static func photo(person: Float, background: Float, radius: Double = personRadius)
        -> GreyPicture
    {
        var random = SystemRandomNumberGenerator()
        let middle = Double(side) / 2
        var values = [Float]()
        for row in 0..<side {
            for column in 0..<side {
                let distance = hypot(Double(column) + 0.5 - middle, Double(row) + 0.5 - middle)
                let noise = Float.random(in: -0.01...0.01, using: &random)
                values.append((distance < radius ? person : background) + noise)
            }
        }
        return GreyPicture(width: side, height: side, values: values)
    }

    /// A coarse mask like Vision's, enlarged to the photo: the disc four pixels off and soft
    /// over about sixteen pixels.
    static func coarseMask(radius: Double) -> GreyPicture {
        let sharp = photo(person: 1, background: 0, radius: radius).mapped { $0 > 0.5 ? 1 : 0 }
        return sharp.boxMean(radius: 4).boxMean(radius: 4)
    }

    /// The distance from the middle at which the mask passes 0.5, along a ray.
    static func edge(of mask: GreyPicture, angle: Double) -> Double? {
        let middle = Double(side) / 2
        var previous: Float = mask[x: side / 2, y: side / 2]
        for step in 1..<(side / 2 - 1) {
            let x = Int(middle + cos(angle) * Double(step))
            let y = Int(middle + sin(angle) * Double(step))
            let value = mask[x: x, y: y]
            if (previous - 0.5) * (value - 0.5) <= 0 { return Double(step) }
            previous = value
        }
        return nil
    }

    @Test(arguments: [(Float(0.85), Float(0.15)), (Float(0.15), Float(0.85))])
    func edgesFitThePhoto(person: Float, background: Float) throws {
        let brightness = Self.photo(person: person, background: background)
        let mask = Self.coarseMask(radius: Self.personRadius + 4)
        let fitted = MaskEdges.fitted(mask, to: [brightness, brightness, brightness])
        for angle in stride(from: 0.0, to: 2 * Double.pi, by: Double.pi / 16) {
            let edge = try #require(Self.edge(of: fitted, angle: angle))
            #expect(abs(edge - Self.personRadius) <= 2, "Edge at angle \(angle) is \(edge)")
        }
    }

    @Test func coarseEdgeIsFarOff() throws {
        // Without fitting, the test mask misses the edge by more than two pixels.
        let mask = Self.coarseMask(radius: Self.personRadius + 4)
        let edge = try #require(Self.edge(of: mask, angle: 0))
        #expect(abs(edge - Self.personRadius) > 2)
    }

    @Test func personAndBackgroundStayWhole() {
        let brightness = Self.photo(person: 0.85, background: 0.15)
        let fitted = MaskEdges.fitted(
            Self.coarseMask(radius: Self.personRadius + 4),
            to: [brightness, brightness, brightness])
        #expect(fitted[x: Self.side / 2, y: Self.side / 2] > 0.97)
        #expect(fitted[x: 5, y: 5] < 0.03)
        #expect(fitted.values.allSatisfy { (0...1).contains($0) })
    }

    @Test func alikeColoursKeepTheCoarseMask() {
        // Person and background almost alike: the photo can't tell, so the coarse mask stays.
        let brightness = Self.photo(person: 0.5, background: 0.5)
        let mask = Self.coarseMask(radius: Self.personRadius + 4)
        let fitted = MaskEdges.fitted(mask, to: [brightness, brightness, brightness])
        let middle = Self.side / 2
        for column in stride(from: middle, to: Self.side, by: 3) {
            #expect(abs(fitted[x: column, y: middle] - mask[x: column, y: middle]) < 0.1)
        }
    }

    @Test func colourTellsApartWhatBrightnessCant() throws {
        // A red person on a green background of the same brightness.
        let red = Self.photo(person: 0.7, background: 0.2)
        let green = Self.photo(person: 0.2, background: 0.7)
        let blue = Self.photo(person: 0.3, background: 0.3)
        let fitted = MaskEdges.fitted(
            Self.coarseMask(radius: Self.personRadius - 4), to: [red, green, blue])
        let edge = try #require(Self.edge(of: fitted, angle: 1))
        #expect(abs(edge - Self.personRadius) <= 2)
    }

    @Test func backgroundColoursInsideThePersonStay() {
        // A shirt as dark as the wall behind, well inside the person, keeps its mask.
        var brightness = Self.photo(person: 0.85, background: 0.15)
        let middle = Self.side / 2
        for row in (middle - 40)..<(middle + 40) {
            for column in (middle - 40)..<(middle + 40) {
                brightness.values[row * Self.side + column] = 0.15
            }
        }
        let fitted = MaskEdges.fitted(
            Self.coarseMask(radius: Self.personRadius + 4),
            to: [brightness, brightness, brightness])
        #expect(fitted[x: middle, y: middle] > 0.97)
    }

    @Test func boxMeanKeepsFlatValuesAtTheEdges() {
        let flat = GreyPicture(width: 9, height: 7, repeating: 0.4)
        let mean = flat.boxMean(radius: 3)
        #expect(mean.values.allSatisfy { abs($0 - 0.4) < 0.0001 })
    }

    @Test func boxMeanAveragesTheSquare() {
        let values = (0..<25).map(Float.init)
        let picture = GreyPicture(width: 5, height: 5, values: values)
        let mean = picture.boxMean(radius: 1)
        // The middle pixel's square holds 6, 7, 8, 11, 12, 13, 16, 17, 18.
        #expect(abs(mean[x: 2, y: 2] - 12) < 0.0001)
        // The corner's square holds 0, 1, 5, 6.
        #expect(abs(mean[x: 0, y: 0] - 3) < 0.0001)
    }
}
