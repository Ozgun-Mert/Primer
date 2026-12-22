import CoreGraphics
import EditCore
import Foundation
import ImageIO
import Vision

/// Works out Auto's correction for a photo: it measures a small copy for light and colour,
/// and asks Vision where the horizon is.
public enum AutoAnalysis {
    /// Light and colour are measured on a copy this small, which is quick and plenty.
    private static let measuredSide = 256

    /// Auto's correction for the photo. Without a horizon, nothing is turned.
    public static func edit(for photo: PhotoFile) -> AutoEdit {
        let statistics = measured(photo).map(PictureStatistics.init(rgb:))
        let light = statistics.map(AutoLight.settings(for:)) ?? LightEdit()
        let horizon = try? horizonAngle(in: photo)
        let turn = horizon.map(Straightening.turn(forHorizonAngle:)) ?? 0
        return AutoEdit(light: light, turn: turn)
    }

    /// The small copy's red, green and blue bytes, in sRGB as screens show them.
    private static func measured(_ photo: PhotoFile) -> [UInt8]? {
        guard
            let picture = PreviewPicture.upright(
                of: photo.originalData, longestSide: measuredSide),
            let colours = CGColorSpace(name: CGColorSpace.sRGB)
        else { return nil }
        let width = picture.width
        let height = picture.height
        var rgbx = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = rgbx.withUnsafeMutableBytes { buffer in
            let context = CGContext(
                data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
                bytesPerRow: width * 4, space: colours,
                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
            context?.draw(picture, in: CGRect(x: 0, y: 0, width: width, height: height))
            return context != nil
        }
        guard drawn else { return nil }
        // Every fourth byte is unused.
        return rgbx.enumerated().compactMap { $0.offset % 4 == 3 ? nil : $0.element }
    }

    /// The horizon's tilt in radians, counter-clockwise when positive, or nil without one.
    private static func horizonAngle(in photo: PhotoFile) throws -> Double? {
        let request = VNDetectHorizonRequest()
        let handler = VNImageRequestHandler(
            data: photo.originalData, orientation: photo.header.orientation)
        try handler.perform([request])
        return request.results?.first.map { Double($0.angle) }
    }
}
