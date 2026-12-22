import SwiftUI

/// Close, Undo, Redo and Save. With very large text, Undo and Redo show only their icons,
/// and VoiceOver still reads their names.
struct EditorTopBar: View {
    let model: EditorModel
    let close: () -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            bar(showsAllNames: true)
            bar(showsAllNames: false)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    @ViewBuilder private func bar(showsAllNames: Bool) -> some View {
        if showsAllNames {
            buttons.labelStyle(.titleAndIcon)
        } else {
            buttons.labelStyle(.iconOnly)
        }
    }

    private var buttons: some View {
        HStack(spacing: 8) {
            Button(action: close) {
                Text("Close", bundle: .module).frame(minHeight: 44)
            }
            Spacer(minLength: 8)
            Button(action: model.undo) {
                Label {
                    Text("Undo", bundle: .module)
                } icon: {
                    Image(systemName: "arrow.uturn.backward")
                }
                .frame(minHeight: 44)
            }
            .disabled(!model.history.canUndo)
            Button(action: model.redo) {
                Label {
                    Text("Redo", bundle: .module)
                } icon: {
                    Image(systemName: "arrow.uturn.forward")
                }
                .frame(minHeight: 44)
            }
            .disabled(!model.history.canRedo)
            saveButton
        }
        .buttonStyle(.bordered)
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
