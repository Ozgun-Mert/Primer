#if DEBUG
    import EditCore
    import SwiftUI

    /// Draws the boxes and outlines that Vision found, on top of the photo.
    ///
    /// Bodies are blue, face boxes yellow and face outlines green, so the owner can see at a
    /// glance whether the lines sit exactly on the lips and eyes.
    struct FindingsDrawing: View {
        let findings: PhotoFindings

        var body: some View {
            Canvas { context, size in
                for person in findings.bodies {
                    let box = Path(Self.rectangle(for: person, in: size))
                    context.stroke(box, with: .color(.blue), lineWidth: 2)
                }
                for face in findings.faces {
                    let box = Path(Self.rectangle(for: face.box, in: size))
                    context.stroke(box, with: .color(.yellow), lineWidth: 2)
                    for outline in Outline.all(of: face) {
                        let line = Self.path(for: outline, in: size)
                        context.stroke(line, with: .color(.green), lineWidth: 1.5)
                    }
                }
            }
            .allowsHitTesting(false)
        }

        private static func rectangle(for area: Area, in size: CGSize) -> CGRect {
            CGRect(
                x: area.x * size.width,
                y: area.y * size.height,
                width: area.width * size.width,
                height: area.height * size.height
            )
        }

        private static func path(for outline: Outline, in size: CGSize) -> Path {
            let points = outline.points.map {
                CGPoint(x: $0.x * size.width, y: $0.y * size.height)
            }
            var path = Path()
            path.addLines(points)
            if outline.isClosed { path.closeSubpath() }
            // A pupil is a single point, so it gets a small ring.
            if points.count == 1, let pupil = points.first {
                path.addEllipse(in: CGRect(x: pupil.x - 3, y: pupil.y - 3, width: 6, height: 6))
            }
            return path
        }
    }

    /// The points of one part of a face, and whether its line goes all the way round.
    private struct Outline {
        let points: [Position]
        let isClosed: Bool

        static func all(of face: FaceFindings) -> [Outline] {
            let open = [
                face.faceContour, face.leftEyebrow, face.rightEyebrow, face.noseCrest,
                face.medianLine, face.nose, face.leftPupil, face.rightPupil,
            ]
            let closed = [face.leftEye, face.rightEye, face.outerLips, face.innerLips]
            let openOutlines = open.map { Outline(points: $0, isClosed: false) }
            let closedOutlines = closed.map { Outline(points: $0, isClosed: true) }
            return openOutlines + closedOutlines
        }
    }
#endif
