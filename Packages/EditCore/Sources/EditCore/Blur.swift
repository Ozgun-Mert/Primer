/// One channel of a patch as numbers, row by row, with a soft blur that keeps its size.
struct Channel {
    let width: Int
    let height: Int
    var values: [Double]

    /// Three box blurs one after the other look almost like a Gaussian blur, and each costs the
    /// same whatever the radius.
    func blurred(radius: Int) -> Channel {
        guard radius > 0 else { return self }
        var channel = self
        for _ in 0..<3 {
            channel = channel.boxBlurred(radius: radius, across: true)
            channel = channel.boxBlurred(radius: radius, across: false)
        }
        return channel
    }

    /// The average of each value with its neighbours up to `radius` away along rows or
    /// columns, repeating the edge values beyond the edge.
    private func boxBlurred(radius: Int, across: Bool) -> Channel {
        let (lines, length) = across ? (height, width) : (width, height)
        var result = values
        let size = Double(2 * radius + 1)
        for line in 0..<lines {
            func index(_ step: Int) -> Int {
                let clamped = min(max(step, 0), length - 1)
                return across ? line * width + clamped : clamped * width + line
            }
            var sum = 0.0
            for step in -radius...radius { sum += values[index(step)] }
            for step in 0..<length {
                result[index(step)] = sum / size
                sum += values[index(step + radius + 1)] - values[index(step - radius)]
            }
        }
        return Channel(width: width, height: height, values: result)
    }
}

extension MakeupPatch {
    /// The red, green and blue channels of the patch.
    var channels: [Channel] {
        (0..<3).map { channel in
            Channel(
                width: area.width, height: area.height,
                values: stride(from: channel, to: pixels.count, by: 4).map { Double(pixels[$0]) })
        }
    }
}
