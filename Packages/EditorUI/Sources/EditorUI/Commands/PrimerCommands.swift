import SwiftUI

/// The menus and keyboard shortcuts, for the Mac and for iPads with a keyboard: open a photo,
/// undo and redo, save, and one shortcut for each tool, so every tool works without touch.
public struct PrimerCommands: Commands {
    @FocusedValue(\.editorFocus) private var editor
    @FocusedValue(\.openPhoto) private var openPhoto

    /// Creates the menus.
    public init() {}

    public var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button {
                openPhoto?()
            } label: {
                Text("Open a Photo…", bundle: .module)
            }
            .keyboardShortcut("o")
            .disabled(openPhoto == nil)
        }
        CommandGroup(replacing: .undoRedo) {
            Button {
                editor?.model.undo()
            } label: {
                Text("Undo", bundle: .module)
            }
            .keyboardShortcut("z")
            .disabled(!(editor?.model.history.canUndo ?? false))
            Button {
                editor?.model.redo()
            } label: {
                Text("Redo", bundle: .module)
            }
            .keyboardShortcut("z", modifiers: [.command, .shift])
            .disabled(!(editor?.model.history.canRedo ?? false))
        }
        CommandGroup(replacing: .saveItem) {
            Button {
                guard let model = editor?.model else { return }
                Task { await model.save() }
            } label: {
                Text("Save", bundle: .module)
            }
            .keyboardShortcut("s")
            .disabled(editor?.place != .app)
        }
        CommandMenu(Text("Tools", bundle: .module)) {
            ToolCommands(model: editor?.model)
        }
    }
}

/// One menu item and shortcut for each tool, in the order of the tool bar.
private struct ToolCommands: View {
    let model: EditorModel?

    var body: some View {
        tool("Auto", key: "1") { model in Task { await model.toggleAuto() } }
        tool("Crop", key: "2") { model in Task { await model.toggleCropping() } }
        tool("Background", key: "3") { model in Task { await model.toggleBackground() } }
        tool("Remove", key: "4") { model in model.toggleRemoving() }
        tool("Light", key: "5") { model in model.toggle(.light) }
        tool("Filters", key: "6") { model in model.toggle(.filters) }
        tool("Face", key: "7") { model in Task { await model.toggleMakeup() } }
        Divider()
        Button {
            model?.isComparing.toggle()
        } label: {
            Text("Compare", bundle: .module)
        }
        .keyboardShortcut("c", modifiers: [.command, .option])
        .disabled(model == nil)
    }

    private func tool(
        _ name: LocalizedStringKey, key: KeyEquivalent, action: @escaping (EditorModel) -> Void
    ) -> some View {
        Button {
            if let model { action(model) }
        } label: {
            Text(name, bundle: .module)
        }
        .keyboardShortcut(key)
        .disabled(model == nil)
    }
}

/// The open editor, for the menus.
struct EditorFocus {
    let model: EditorModel
    let place: EditorPlace
}

extension FocusedValues {
    /// The editor of the window in front.
    @Entry var editorFocus: EditorFocus?

    /// Opens a photo from a file, while the first screen is in front.
    @Entry var openPhoto: (() -> Void)?
}
