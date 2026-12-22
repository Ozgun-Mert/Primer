import EditCore
import SwiftUI

/// The line above the shapes: what to do next, or a warning when a print would look blurry.
struct CropHint: View {
    let model: EditorModel

    var body: some View {
        Group {
            if isBlurryPrint {
                Label {
                    Text("This print would look blurry. Choose a smaller size.", bundle: .module)
                } icon: {
                    Image(systemName: "exclamationmark.triangle")
                }
                .foregroundStyle(.primary)
            } else {
                Text(
                    "Choose a shape, then tap a person to put them in the middle.", bundle: .module
                )
                .foregroundStyle(.secondary)
            }
        }
        .font(.callout)
        .multilineTextAlignment(.center)
        .padding(.horizontal)
    }

    private var isBlurryPrint: Bool {
        guard case .print(let size) = model.cropChoice, let area = model.history.current.crop.area
        else { return false }
        return size.looksBlurry(from: area.pixels(on: model.photoSize))
    }
}
