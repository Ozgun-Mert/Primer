import EditCore
import SwiftUI

/// The line above the shapes: what to do next, a warning when a print would look blurry, or
/// what to know about an ID photo.
struct CropHint: View {
    let model: EditorModel

    var body: some View {
        VStack(spacing: 8) {
            hint
            if model.canFillBackground {
                Button {
                    model.fillBackground()
                } label: {
                    Label {
                        Text("Fill background", bundle: .module)
                    } icon: {
                        Image(systemName: "rectangle.righthalf.inset.filled")
                    }
                    .frame(minHeight: 44)
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private var hint: some View {
        Group {
            if case .idPhoto = model.cropChoice {
                warning(idPhotoText)
            } else if model.canFillBackground {
                Text(
                    "This person is close to the edge. Fill background puts them in the middle.",
                    bundle: .module
                )
                .foregroundStyle(.primary)
            } else if isBlurryPrint {
                warning("This print would look blurry. Choose a smaller size.")
            } else {
                Text(
                    "Choose a shape, then tap a person to put them in the middle.", bundle: .module
                )
                .foregroundStyle(.primary)
            }
        }
        .font(.callout)
        .multilineTextAlignment(.center)
        // The photo above gives way, so the line is never cut off at large text sizes.
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal)
    }

    private func warning(_ text: LocalizedStringKey) -> some View {
        Label {
            Text(text, bundle: .module)
        } icon: {
            Image(systemName: "exclamationmark.triangle")
        }
        .foregroundStyle(.primary)
    }

    /// ID photos always remind people to check the rules, unless something needs fixing first.
    private var idPhotoText: LocalizedStringKey {
        switch model.cropSession.idPhotoProblem {
        case .noFace:
            "Primer can't find a face. Use a photo that faces the camera."
        case .tooClose:
            "The head is too large for this photo. Take one from a little further away."
        case nil:
            "Check your authority's own photo rules. Retouching is off for ID photos."
        }
    }

    private var isBlurryPrint: Bool {
        guard case .print(let size) = model.cropChoice, let area = model.history.current.crop.area
        else { return false }
        return size.looksBlurry(from: area.pixels(on: model.photoSize))
    }
}
