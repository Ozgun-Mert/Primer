import EditCore
import SwiftUI

/// The photo for the remove tool: a finger circles or brushes over what should disappear, and
/// a magnifier shows what lies under the finger.
struct RemoveCanvas: View {
    let model: EditorModel

    /// Where the finger went so far, in shares of the shown picture.
    @State private var path: [Position] = []

    /// Where a hovering Apple Pencil or the Mac's pointer is, so its outline shows how much a
    /// line there would remove.
    @State private var hover: CGPoint?

    var body: some View {
        GeometryReader { space in
            if let picture = model.shownPicture {
                let size = CGSize(width: picture.width, height: picture.height)
                let photo = FittedPicture.rect(of: size, in: space.size)
                ZStack(alignment: .topLeading) {
                    Image(picture, scale: 1, label: Text("Your photo", bundle: .module))
                        .resizable()
                        .frame(width: photo.width, height: photo.height)
                        .position(x: photo.midX, y: photo.midY)
                    line(on: photo)
                    if let hover, path.isEmpty {
                        let radius = brushRadius(on: photo)
                        Circle()
                            .strokeBorder(Color.accentColor, lineWidth: 2)
                            .frame(width: 2 * radius, height: 2 * radius)
                            .position(hover)
                            .allowsHitTesting(false)
                    }
                    if let finger = path.last {
                        RemoveMagnifier(
                            picture: picture, photo: photo, finger: finger,
                            line: line(on: photo), space: space.size)
                    }
                }
                .contentShape(Rectangle())
                .gesture(drawing(on: photo))
                .onContinuousHover { phase in
                    switch phase {
                    case .active(let point): hover = point
                    case .ended: hover = nil
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("Your photo", bundle: .module))
                // VoiceOver passes the finger straight through, so its users can draw too.
                .accessibilityAddTraits(.allowsDirectInteraction)
                .accessibilityHint(
                    Text("Draw around what should disappear, or brush over it.", bundle: .module))
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    /// How far the line reaches on the screen, in points.
    private func brushRadius(on photo: CGRect) -> Double {
        // The shown picture may be cropped, so it shows only part of the photo's width.
        let cropShare = max(model.history.current.crop.area?.width ?? 1, 0.01)
        let pointsPerPixel = photo.width / (cropShare * Double(model.photoSize.width))
        return model.brushRadius(pointsPerPixel: pointsPerPixel)
    }

    /// The finger's line, as wide as the part it removes.
    private func line(on photo: CGRect) -> some View {
        let radius = brushRadius(on: photo)
        return Path { line in
            let points = path.map {
                CGPoint(x: photo.minX + $0.x * photo.width, y: photo.minY + $0.y * photo.height)
            }
            guard let first = points.first else { return }
            line.move(to: first)
            for point in points.dropFirst() { line.addLine(to: point) }
        }
        .stroke(
            Color.accentColor.opacity(0.5),
            style: StrokeStyle(lineWidth: 2 * radius, lineCap: .round, lineJoin: .round)
        )
        .allowsHitTesting(false)
    }

    private func drawing(on photo: CGRect) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { drag in
                let point = Position(
                    x: min(max((drag.location.x - photo.minX) / photo.width, 0), 1),
                    y: min(max((drag.location.y - photo.minY) / photo.height, 0), 1))
                path.append(point)
            }
            .onEnded { _ in
                let finished = path
                path = []
                model.remove(along: finished)
            }
    }
}

/// A round window that shows the photo larger under the finger, in the top corner away from
/// it, so the finger doesn't hide what it draws around.
struct RemoveMagnifier<Line: View>: View {
    let picture: CGImage
    let photo: CGRect
    let finger: Position
    let line: Line
    let space: CGSize

    /// The window's size in points, and how much larger it shows the photo.
    private let side = 120.0
    private let enlargement = 2.5

    var body: some View {
        let fingerPoint = CGPoint(
            x: photo.minX + finger.x * photo.width, y: photo.minY + finger.y * photo.height)
        let onLeft = fingerPoint.x > space.width / 2
        ZStack(alignment: .topLeading) {
            ZStack(alignment: .topLeading) {
                Image(picture, scale: 1, label: Text("Your photo", bundle: .module))
                    .resizable()
                    .frame(width: photo.width, height: photo.height)
                    .position(x: photo.midX, y: photo.midY)
                line
            }
            .frame(width: space.width, height: space.height, alignment: .topLeading)
            .scaleEffect(enlargement, anchor: .topLeading)
            .offset(
                x: side / 2 - fingerPoint.x * enlargement,
                y: side / 2 - fingerPoint.y * enlargement)
        }
        .frame(width: side, height: side, alignment: .topLeading)
        .clipShape(Circle())
        .overlay(Circle().strokeBorder(.white, lineWidth: 3))
        .shadow(radius: 4)
        .offset(x: onLeft ? 12 : space.width - side - 12, y: 12)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}
