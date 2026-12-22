import EditCore
import SwiftUI

/// The frame on the whole photo: the part outside it is darkened, and a white line with a
/// dark edge shows on both light and dark photos. Profile pictures also show their circle, and
/// ID photos the outline where the head belongs.
struct CropFrame: View {
    /// The photo's rectangle on the screen.
    let photo: CGRect

    /// The kept part, as fractions of the photo.
    let area: Area

    let isRound: Bool

    /// Where the head belongs in an ID photo, from crown to chin as fractions of the frame.
    let head: (crown: Double, chin: Double)?

    /// A head is about three quarters as wide as it is tall.
    private let headWidthPerHeight = 0.75

    var body: some View {
        let frame = CGRect(
            x: photo.minX + area.x * photo.width,
            y: photo.minY + area.y * photo.height,
            width: area.width * photo.width,
            height: area.height * photo.height)
        ZStack {
            Path { path in
                path.addRect(photo)
                path.addRect(frame)
            }
            .fill(.black.opacity(0.55), style: FillStyle(eoFill: true))
            outline(Rectangle(), in: frame)
            if isRound {
                outline(Circle(), in: frame)
            }
            if let head {
                let height = (head.chin - head.crown) * frame.height
                let outlineFrame = CGRect(
                    x: frame.midX - height * headWidthPerHeight / 2,
                    y: frame.minY + head.crown * frame.height,
                    width: height * headWidthPerHeight, height: height)
                outline(Ellipse(), in: outlineFrame, dashed: true)
            }
        }
        .allowsHitTesting(false)
    }

    private func outline(_ shape: some Shape, in frame: CGRect, dashed: Bool = false)
        -> some View
    {
        let dashes: [CGFloat] = dashed ? [8, 6] : []
        return ZStack {
            shape.stroke(.black.opacity(0.6), style: StrokeStyle(lineWidth: 4, dash: dashes))
            shape.stroke(.white, style: StrokeStyle(lineWidth: 2, dash: dashes))
        }
        .frame(width: frame.width, height: frame.height)
        .position(x: frame.midX, y: frame.midY)
    }
}
