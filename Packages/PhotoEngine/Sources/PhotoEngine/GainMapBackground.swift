import EditCore
import Foundation

/// How a changed background changes an HDR gain map, which says how much brighter each part
/// of the photo shines on an HDR screen.
///
/// A replaced background gets no extra brightness, because the old background's highlights
/// would shine through the new one. A blurred background gets its brightness blurred the same
/// way, so no sharp highlights sit on the soft background.
struct GainMapBackground {
    /// The foreground mask on the camera's stored pixels, at any small size.
    let mask: GreyPicture

    /// The blur's size as a share of the longer side, or nil when the background was replaced.
    let blurShare: Double?
}

extension GainMapPixels {
    /// The number of 8-bit channels for each kind of gain map that has them, or nil for the
    /// kinds that store 16-bit or floating point numbers, which keep their brightness.
    static func eightBitChannels(of format: UInt32) -> Int? {
        switch String(fourLetters: format) {
        case "L008": 1
        case "2C08": 2
        case "24RG", "BGRA", "RGBA": 3
        default: nil
        }
    }

    /// The gain map with its background changed like the photo's.
    func changing(_ background: GainMapBackground, channels: Int) -> GainMapPixels {
        let mask = background.mask.resized(width: width, height: height)
        var result = self
        for channel in 0..<channels {
            let values = GreyPicture(
                width: width, height: height,
                values: (0..<(width * height)).map { Float(byte(at: $0, channel: channel)) })
            let changed: GreyPicture
            if let share = background.blurShare {
                let radius = max(Int((share * Double(max(width, height))).rounded()), 1)
                changed = Self.blurredBehind(values, mask: mask, radius: radius)
            } else {
                changed = values.combined(with: mask, *)
            }
            for index in 0..<(width * height) {
                let value = min(max(changed.values[index].rounded(), 0), 255)
                result.bytes[offset(of: index, channel: channel)] = UInt8(value)
            }
        }
        return result
    }

    /// Where the mask is 0, the values blurred over the background only; where it is 1, the
    /// values as they were.
    private static func blurredBehind(_ values: GreyPicture, mask: GreyPicture, radius: Int)
        -> GreyPicture
    {
        let weights = mask.mapped { max(0, 1 - Float(BackgroundDrawing.exclusion) * $0) }
        // Three box blurs one after the other look almost like a Gaussian blur.
        var sums = values.combined(with: weights, *)
        var totals = weights
        for _ in 0..<3 {
            sums = sums.boxMean(radius: radius)
            totals = totals.boxMean(radius: radius)
        }
        return GreyPicture(
            width: values.width, height: values.height,
            values: (0..<values.values.count).map { index in
                let total = totals.values[index]
                let blurred = total > 0.01 ? sums.values[index] / total : values.values[index]
                let front = mask.values[index]
                return front * values.values[index] + (1 - front) * blurred
            })
    }

    private func offset(of index: Int, channel: Int) -> Int {
        (index / width) * bytesPerRow + (index % width) * bytesPerPixel + channel
    }

    private func byte(at index: Int, channel: Int) -> UInt8 {
        bytes[offset(of: index, channel: channel)]
    }
}

extension String {
    /// The four letters of a Core Video pixel format, such as L008.
    init(fourLetters format: UInt32) {
        self.init(
            (0..<4).map { index in
                Character(UnicodeScalar(UInt8((format >> (24 - index * 8)) & 0xFF)))
            })
    }
}
