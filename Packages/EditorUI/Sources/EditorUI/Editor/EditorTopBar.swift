import SwiftUI

/// Close, Undo, Redo and Save. With large text, the buttons move onto two or four rows, so
/// every name stays visible.
struct EditorTopBar: View {
    let model: EditorModel
    let close: () -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                closeButton
                Spacer(minLength: 8)
                undoButton
                redoButton
                saveButton
            }
            VStack(spacing: 8) {
                HStack {
                    closeButton
                    Spacer(minLength: 8)
                    saveButton
                }
                HStack {
                    undoButton
                    redoButton
                    Spacer(minLength: 0)
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                closeButton
                undoButton
                redoButton
                saveButton
            }
        }
        .buttonStyle(BarButtonStyle())
        .padding(.horizontal)
        .padding(.vertical, 8)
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
