import CoreGraphics
import CoreImage
import EditCore
import ImageIO

/// Levels a tilted horizon: the picture turns around its middle and is enlarged just enough
/// that no empty corner shows, so it keeps its size in pixels.
enum TurnDrawing {
    /// The picture turned by `turn` radians, counter-clockwise when positive, in its own frame.
    static func turning(_ picture: CIImage, by turn: Double) -> CIImage {
        guard turn != 0 else { return picture }
        let frame = picture.extent
        let enlargement = Straightening.enlargement(
            for: turn, width: frame.width, height: frame.height)
        let move = CGAffineTransform(translationX: -frame.midX, y: -frame.midY)
            .concatenating(CGAffineTransform(rotationAngle: turn))
            .concatenating(CGAffineTransform(scaleX: enlargement, y: enlargement))
            .concatenating(CGAffineTransform(translationX: frame.midX, y: frame.midY))
        // Repeating the edge pixels keeps the edges from fading while the picture turns.
        return picture.clampedToExtent().transformed(by: move).cropped(to: frame)
    }

    /// The turn as seen on the camera's stored pixels. A mirrored photo turns the other way.
    static func storedTurn(_ turn: Double, orientation: CGImagePropertyOrientation) -> Double {
        let mirrored: [CGImagePropertyOrientation] = [
            .upMirrored, .downMirrored, .leftMirrored, .rightMirrored,
        ]
        return mirrored.contains(orientation) ? -turn : turn
    }
}
