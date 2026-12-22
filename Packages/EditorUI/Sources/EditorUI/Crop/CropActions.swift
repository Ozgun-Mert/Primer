import EditCore
import SwiftUI

/// The crop frame for VoiceOver: what it shows, and actions that do what fingers do on screen.
struct CropActions: ViewModifier {
    let model: EditorModel

    /// One step moves the frame by this share of the photo.
    private let step = 0.05

    /// One step zooms by this factor.
    private let zoomStep = 1.2

    func body(content: Content) -> some View {
        content
            .accessibilityLabel(Text("Crop frame", bundle: .module))
            .accessibilityValue(frameValue)
            .accessibilityHint(
                Text(
                    "Choose a shape, then tap a person to put them in the middle.", bundle: .module)
            )
            .accessibilityAction(named: Text("Move left", bundle: .module)) { move(x: step) }
            .accessibilityAction(named: Text("Move right", bundle: .module)) { move(x: -step) }
            .accessibilityAction(named: Text("Move up", bundle: .module)) { move(y: step) }
            .accessibilityAction(named: Text("Move down", bundle: .module)) { move(y: -step) }
            .accessibilityAction(named: Text("Zoom in", bundle: .module)) {
                model.moveCrop(by: .zero, zoom: zoomStep)
            }
            .accessibilityAction(named: Text("Zoom out", bundle: .module)) {
                model.moveCrop(by: .zero, zoom: 1 / zoomStep)
            }
            .accessibilityActions {
                ForEach(Array(model.cropSession.faceMiddles.enumerated()), id: \.offset) { item in
                    Button {
                        Task { await model.centre(on: item.element) }
                    } label: {
                        Text("Put person \(item.offset + 1) in the middle", bundle: .module)
                    }
                }
            }
    }

    private var frameValue: Text {
        guard let choice = model.cropChoice else {
            return Text("The whole photo", bundle: .module)
        }
        return Text(choice.name, bundle: .module)
    }

    /// Moving the photo one way moves the frame the other way, as with a finger.
    private func move(x: Double = 0, y: Double = 0) {
        model.moveCrop(by: CGSize(width: x, height: y), zoom: 1)
    }
}
