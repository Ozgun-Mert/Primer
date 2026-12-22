import SwiftUI

/// Close, Undo, Redo and Save. With large text, the buttons stand one below the other, so
/// every name stays visible.
struct EditorTopBar: View {
    let model: EditorModel
    let close: () -> Void

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        layout {
            closeButton
            undoButton
            redoButton
            saveButton
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .buttonStyle(BarButtonStyle())
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    /// One layout that changes direction keeps each button the same button, so its text grows
    /// with the text size instead of being swapped for another view.
    private var layout: AnyLayout {
        // Above the standard text size, the four buttons no longer fit side by side on a phone.
        if textSize >= .xLarge {
            return AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
        }
        return AnyLayout(HStackLayout(spacing: 8))
    }

    private var closeButton: some View {
        Button(action: close) {
            Text("Close", bundle: .module)
        }
    }

    private var undoButton: some View {
        Button(action: model.undo) {
            Label {
                Text("Undo", bundle: .module)
            } icon: {
                Image(systemName: "arrow.uturn.backward")
            }
        }
        .disabled(!model.history.canUndo)
    }

    private var redoButton: some View {
        Button(action: model.redo) {
            Label {
                Text("Redo", bundle: .module)
            } icon: {
                Image(systemName: "arrow.uturn.forward")
            }
        }
        .disabled(!model.history.canRedo)
    }

    private var saveButton: some View {
        Button {
            Task { await model.save() }
        } label: {
            Text("Save", bundle: .module)
                .frame(minHeight: 44)
                .foregroundStyle(.background)
        }
        .buttonStyle(.borderedProminent)
        .disabled(model.saving == .inProgress)
    }
}
