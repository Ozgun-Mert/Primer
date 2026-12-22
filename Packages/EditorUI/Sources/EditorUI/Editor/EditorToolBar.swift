import SwiftUI

/// The tools below the photo. Each one is a button with a word, and the open one shows a tick,
/// so colour is not the only sign.
struct EditorToolBar: View {
    @Bindable var model: EditorModel

    var body: some View {
        HStack(spacing: 8) {
            Toggle(isOn: cropping) {
                Label {
                    Text("Crop", bundle: .module)
                } icon: {
                    Image(systemName: model.isCropping ? "checkmark" : "crop")
                }
                .frame(minHeight: 44)
            }
            .toggleStyle(.button)
            if !model.isCropping {
                Toggle(isOn: $model.isComparing) {
                    Label {
                        Text("Compare", bundle: .module)
                    } icon: {
                        Image(systemName: "square.split.2x1")
                    }
                    .frame(minHeight: 44)
                }
                .toggleStyle(.button)
            }
        }
        .buttonStyle(.bordered)
        .padding()
    }

    private var cropping: Binding<Bool> {
        Binding {
            model.isCropping
        } set: { _ in
            Task { await model.toggleCropping() }
        }
    }
}
