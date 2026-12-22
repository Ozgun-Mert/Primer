import EditCore
import SwiftUI

/// The whole photo with the crop frame. Tapping a person puts them in the middle. One finger
/// moves the photo inside the frame and two fingers zoom it.
struct CropCanvas: View {
    let model: EditorModel

    /// How far a finger has moved the photo, as fractions of the photo, until it lifts.
    @State private var movement = CGSize.zero

    /// How far two fingers have zoomed, until they lift.
    @State private var zoom = 1.0

    var body: some View {
        GeometryReader { space in
            if let picture = model.cropSession.wholePicture {
                let size = CGSize(width: picture.width, height: picture.height)
                let photo = FittedPicture.rect(of: size, in: space.size)
                ZStack(alignment: .topLeading) {
                    Image(picture, scale: 1, label: Text("Your photo", bundle: .module))
                        .resizable()
                        .frame(width: photo.width, height: photo.height)
                        .position(x: photo.midX, y: photo.midY)
                    if let area = shownArea {
                        CropFrame(
                            photo: photo, area: area,
                            isRound: model.cropChoice == .profilePicture, head: headOutline)
                    }
                }
                .contentShape(Rectangle())
                .gesture(tapping(on: photo))
                .simultaneousGesture(moving(on: photo))
                .simultaneousGesture(zooming)
                // One element for VoiceOver, with the frame's name and its actions.
                .accessibilityElement(children: .ignore)
                .modifier(CropActions(model: model))
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    private var headOutline: (crown: Double, chin: Double)? {
        guard case .idPhoto(let document) = model.cropChoice else { return nil }
        return document.headOutline
    }

    /// The frame as it is now, while a finger is still moving it.
    private var shownArea: Area? {
        model.movedCrop(by: movement, zoom: zoom)
    }

    private func tapping(on photo: CGRect) -> some Gesture {
        SpatialTapGesture().onEnded { tap in
            guard photo.contains(tap.location) else { return }
            let position = Position(
                x: (tap.location.x - photo.minX) / photo.width,
                y: (tap.location.y - photo.minY) / photo.height)
            Task { await model.centre(on: position) }
        }
    }

    private func moving(on photo: CGRect) -> some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { drag in
                movement = CGSize(
                    width: drag.translation.width / photo.width,
                    height: drag.translation.height / photo.height)
            }
            .onEnded { _ in
                model.moveCrop(by: movement, zoom: zoom)
                movement = .zero
            }
    }

    private var zooming: some Gesture {
        MagnifyGesture()
            .onChanged { pinch in
                zoom = pinch.magnification
            }
            .onEnded { _ in
                model.moveCrop(by: movement, zoom: zoom)
                zoom = 1
            }
    }
}
