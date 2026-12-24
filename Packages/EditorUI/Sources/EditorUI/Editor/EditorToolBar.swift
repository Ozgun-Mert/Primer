import SwiftUI

/// The tools below the photo. Each one is a button with its word under its icon, so they fit
/// side by side on a phone, and the one that is on shows a tick, so colour is not the only
/// sign. With large text, the row scrolls.
struct EditorToolBar: View {
    let model: EditorModel

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                toolToggle("Auto", icon: "wand.and.stars", isOn: model.isAutoOn) {
                    Task { await model.toggleAuto() }
                }
                toolToggle("Crop", icon: "crop", isOn: model.isCropping) {
                    Task { await model.toggleCropping() }
                }
                toolToggle(
                    "Background", icon: "person.and.background.dotted",
                    isOn: model.openTool == .background
                ) {
                    Task { await model.toggleBackground() }
                }
                toolToggle("Remove", icon: "eraser", isOn: model.openTool == .remove) {
                    model.toggleRemoving()
                }
                toolToggle("Light", icon: "sun.max", isOn: model.openTool == .light) {
                    model.toggle(.light)
                }
                toolToggle("Filters", icon: "camera.filters", isOn: model.openTool == .filters) {
                    model.toggle(.filters)
                }
                toolToggle("Face", icon: "face.smiling", isOn: model.openTool == .face) {
                    Task { await model.toggleMakeup() }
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
            VStack(spacing: 2) {
                Image(systemName: isOn ? "checkmark" : icon)
                Text(name, bundle: .module)
                    .font(.caption)
            }
            .frame(minWidth: 56, minHeight: 44)
        }
        .toggleStyle(.button)
    }
}
