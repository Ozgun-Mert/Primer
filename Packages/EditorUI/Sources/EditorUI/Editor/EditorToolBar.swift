import SwiftUI

/// The tools below the photo, or beside it on wide screens. Each one is a button with its word
/// under its icon, and the one that is on shows a tick, so colour is not the only sign. Below
/// the photo they stand in one row where they fit, and in two rows on a narrow phone, so every
/// tool is in sight. With large text, the row scrolls, because two rows of large words would
/// hide the photo.
struct EditorToolBar: View {
    let model: EditorModel

    /// Beside the photo, the tools wrap onto more lines, so all of them show at once.
    let isWide: Bool

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        Group {
            if isWide {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], spacing: 8) {
                    tools
                }
                .padding()
            } else if textSize.isAccessibilitySize {
                ScrollView(.horizontal) {
                    HStack(spacing: 8) { tools }.padding()
                }
                .scrollIndicators(.hidden)
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { tools }.padding()
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 8)], spacing: 8) {
                        tools
                    }
                    .padding()
                }
            }
        }
        .buttonStyle(.bordered)
    }

    /// Every tool, in the order of the spec.
    @ViewBuilder private var tools: some View {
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
