import SwiftUI

/// The tools below the photo. Each one is a button with a word, and the one that is on shows a
/// tick, so colour is not the only sign. On a narrow screen, the row scrolls.
struct EditorToolBar: View {
    @Bindable var model: EditorModel

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                toolToggle("Auto", icon: "wand.and.stars", isOn: model.isAutoOn) {
                    Task { await model.toggleAuto() }
                }
                toolToggle("Crop", icon: "crop", isOn: model.isCropping) {
                    Task { await model.toggleCropping() }
                }
                toolToggle("Light", icon: "sun.max", isOn: model.openTool == .light) {
                    model.toggle(.light)
                }
                toolToggle("Filters", icon: "camera.filters", isOn: model.openTool == .filters) {
                    model.toggle(.filters)
                }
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
            .padding()
        }
        .scrollIndicators(.hidden)
        .buttonStyle(.bordered)
    }

    /// A tool that is on or off. Tapping it runs the action, which switches it.
    private func toolToggle(
        _ name: LocalizedStringKey, icon: String, isOn: Bool, action: @escaping () -> Void
    ) -> some View {
        Toggle(
            isOn: Binding {
                isOn
            } set: { _ in
                action()
            }
        ) {
            Label {
                Text(name, bundle: .module)
            } icon: {
                Image(systemName: isOn ? "checkmark" : icon)
            }
            .frame(minHeight: 44)
        }
        .toggleStyle(.button)
    }
}
