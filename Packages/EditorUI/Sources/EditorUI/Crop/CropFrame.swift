import EditCore
import SwiftUI

/// The frame on the whole photo: the part outside it is darkened, and a white line with a
/// dark edge shows on both light and dark photos. Profile pictures also show their circle.
struct CropFrame: View {
    /// The photo's rectangle on the screen.
    let photo: CGRect

    /// The kept part, as fractions of the photo.
    let area: Area

    let isRound: Bool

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
        }
        .allowsHitTesting(false)
    }

    private func outline(_ shape: some Shape, in frame: CGRect) -> some View {
        ZStack {
            shape.stroke(.black.opacity(0.6), lineWidth: 4)
            shape.stroke(.white, lineWidth: 2)
        }
        .frame(width: frame.width, height: frame.height)
        .position(x: frame.midX, y: frame.midY)
    }
}
