/// One channel of a picture as numbers, row by row from the top left, such as a mask that is 1
/// on a person and 0 on the background, or the brightness of a photo.
public struct GreyPicture: Equatable, Sendable {
    /// The width in pixels.
    public let width: Int

    /// The height in pixels.
    public let height: Int

    /// One number for every pixel, row by row from the top left.
    public var values: [Float]

    /// Creates a picture from its size and one number for every pixel.
    public init(width: Int, height: Int, values: [Float]) {
        precondition(values.count == width * height, "One value per pixel")
        self.width = width
        self.height = height
        self.values = values
    }

    /// Creates a picture of the given size with the same number everywhere.
    public init(width: Int, height: Int, repeating value: Float) {
        self.init(
            width: width, height: height, values: Array(repeating: value, count: width * height))
    }

    /// The number of the pixel in the given column and row, counted from the top left.
    public subscript(x x: Int, y y: Int) -> Float {
        values[y * width + x]
    }

    /// The average of each value and its neighbours up to `radius` away in a square. Near the
    /// edges only the part of the square inside the picture counts, so the edges don't fade.
    public func boxMean(radius: Int) -> GreyPicture {
        guard radius > 0 else { return self }
        let rows = Lines(count: height, length: width, step: 1, lineStep: width)
        let columns = Lines(count: width, length: height, step: width, lineStep: 1)
        let across = Self.boxMeans(values, along: rows, radius: radius)
        let down = Self.boxMeans(across, along: columns, radius: radius)
        return GreyPicture(width: width, height: height, values: down)
    }

    /// Each value of the picture combined with the same pixel of another picture.
    public func combined(with other: GreyPicture, _ combine: (Float, Float) -> Float) -> GreyPicture
    {
        precondition(other.width == width && other.height == height, "Pictures of the same size")
        return GreyPicture(
            width: width, height: height, values: zip(values, other.values).map(combine))
    }

    /// Each value changed on its own.
    public func mapped(_ change: (Float) -> Float) -> GreyPicture {
        GreyPicture(width: width, height: height, values: values.map(change))
    }

    /// The same picture at another size, where each new pixel copies its nearest old pixel.
    public func resized(width newWidth: Int, height newHeight: Int) -> GreyPicture {
        var result = [Float]()
        result.reserveCapacity(newWidth * newHeight)
        for row in 0..<newHeight {
            let oldRow = min(row * height / newHeight, height - 1)
            for column in 0..<newWidth {
                result.append(values[oldRow * width + min(column * width / newWidth, width - 1)])
            }
        }
        return GreyPicture(width: newWidth, height: newHeight, values: result)
    }

    /// The rows or the columns of a picture: `step` moves along a line and `lineStep` moves to
    /// the next line.
    private struct Lines {
        let count: Int
        let length: Int
        let step: Int
        let lineStep: Int
    }

    /// Running averages along lines, which costs the same whatever the radius.
    private static func boxMeans(_ values: [Float], along lines: Lines, radius: Int) -> [Float] {
        let (length, step) = (lines.length, lines.step)
        var result = values
        values.withUnsafeBufferPointer { input in
            result.withUnsafeMutableBufferPointer { output in
                for line in 0..<lines.count {
                    let start = line * lines.lineStep
                    // Double keeps long sums exact enough.
                    var sum = 0.0
                    for index in 0..<min(radius, length) {
                        sum += Double(input[start + index * step])
                    }
                    for index in 0..<length {
                        let entering = index + radius
                        if entering < length { sum += Double(input[start + entering * step]) }
                        let leaving = index - radius - 1
                        if leaving >= 0 { sum -= Double(input[start + leaving * step]) }
                        let count = min(entering, length - 1) - max(index - radius, 0) + 1
                        output[start + index * step] = Float(sum / Double(count))
                    }
                }
            }
        }
        return result
    }
}
