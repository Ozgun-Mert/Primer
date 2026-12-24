import EditCore
import PhotoEngine
import PhotosUI
import SwiftUI

/// The first screen: one large button that opens Apple's photo picker, the recent edits below
/// it, and the editor once a photo is chosen.
public struct StartScreen: View {
    @State private var chosenPhoto: PhotosPickerItem?
    @State private var editor: EditorModel?
    @State private var recentEdits: [RecentEdit] = []
    @State private var editToDelete: RecentEdit?
    @State private var isOpening = false
    @State private var couldNotOpen = false
    @State private var batch: BatchModel?

    private let store = RecentEditsStore.onThisDevice()

    /// Wide enough for a thumb, narrow enough that the button doesn't stretch across a Mac window.
    private let largestWidth = 400.0

    /// Creates the first screen.
    public init() {}

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    choosePhotoButton
                    ManyPhotosButton { loads in
                        batch = BatchModel(loads: loads, store: store)
                    }
                    status
                    if !recentEdits.isEmpty {
                        recentEditsList
                    }
                    testScreenLink
                }
                .padding()
                .frame(maxWidth: largestWidth)
                .frame(maxWidth: .infinity)
            }
            .navigationDestination(isPresented: isEditing) {
                if let editor {
                    EditorScreen(model: editor) { self.editor = nil }
                }
            }
            .navigationDestination(isPresented: isEditingMany) {
                if let batch {
                    BatchScreen(model: batch) { self.batch = nil }
                }
            }
        }
        .onChange(of: chosenPhoto) { _, item in
            guard let item else { return }
            Task { await open(item) }
        }
        .onChange(of: editor == nil) { _, isClosed in
            if isClosed { recentEdits = store.all() }
        }
        .confirmationDialog(
            Text("Delete this edit? The photo in Photos stays.", bundle: .module),
            isPresented: isAskingToDelete,
            titleVisibility: .visible
        ) {
            Button(role: .destructive) {
                deleteChosenEdit()
            } label: {
                Text("Delete edit", bundle: .module)
            }
        }
        .task { start() }
        .modifier(
            PhotoFileOpening(isEnabled: editor == nil && batch == nil) { data in
                if let data { openNewEdit(of: data) } else { couldNotOpen = true }
            })
    }

    private var choosePhotoButton: some View {
        PhotosPicker(
            selection: $chosenPhoto,
            matching: .images,
            // Apple then hands over the original file instead of a converted copy.
            preferredItemEncoding: .current
        ) {
            Text("Choose a photo", bundle: .module, comment: "The large button on the first screen")
                .font(.title2.weight(.semibold))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 44)
                // White on the light accent colour, black on the dark one, for strong contrast.
                .foregroundStyle(.background)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.extraLarge)
    }

    @ViewBuilder private var status: some View {
        if isOpening {
            ProgressView { Text("Opening the photo", bundle: .module) }
        }
        if couldNotOpen {
            let problem = "This photo can't be opened. Primer opens HEIC, JPEG and PNG photos."
            Text(LocalizedStringKey(problem), bundle: .module)
                .multilineTextAlignment(.center)
        }
    }

    private var recentEditsList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent edits", bundle: .module)
                .font(.title3.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            ForEach(recentEdits) { edit in
                RecentEditRow(edit: edit, store: store) {
                    continueEditing(edit)
                } delete: {
                    editToDelete = edit
                }
            }
        }
    }

    @ViewBuilder private var testScreenLink: some View {
        #if DEBUG
            // Test builds also offer the check of Apple's face detection from milestone 1.
            NavigationLink {
                FindingsTestScreen()
            } label: {
                Text("Test face detection", bundle: .module).frame(minHeight: 44)
            }
            .buttonStyle(.bordered)
        #endif
    }

    private var isEditing: Binding<Bool> {
        Binding {
            editor != nil
        } set: { isShown in
            if !isShown { editor = nil }
        }
    }

    private var isEditingMany: Binding<Bool> {
        Binding {
            batch != nil
        } set: { isShown in
            if !isShown { batch = nil }
        }
    }

    private var isAskingToDelete: Binding<Bool> {
        Binding {
            editToDelete != nil
        } set: { isShown in
            if !isShown { editToDelete = nil }
        }
    }

    private func start() {
        #if DEBUG
            TestLaunch.prepare(store)
        #endif
        recentEdits = store.all()
        #if DEBUG
            if let data = TestLaunch.pictureToOpen() {
                openNewEdit(of: data)
            }
            if let loads = TestLaunch.batchToOpen() {
                batch = BatchModel(loads: loads, store: store, save: { _ in })
            }
        #endif
    }

    private func open(_ item: PhotosPickerItem) async {
        isOpening = true
        couldNotOpen = false
        defer {
            isOpening = false
            chosenPhoto = nil
        }
        guard let data = try? await item.loadTransferable(type: Data.self) else {
            couldNotOpen = true
            return
        }
        openNewEdit(of: data)
    }

    private func openNewEdit(of data: Data) {
        guard let photo = try? PhotoFile(data: data) else {
            couldNotOpen = true
            return
        }
        // If the copy can't be kept, the photo still opens, and only continuing later is lost.
        let edit = try? store.add(original: data, format: photo.format, at: Date())
        editor = EditorModel(photo: photo, recentEdit: edit, recentEdits: store)
    }

    private func continueEditing(_ edit: RecentEdit) {
        let data = try? store.original(of: edit)
        guard let data, let photo = try? PhotoFile(data: data) else {
            couldNotOpen = true
            return
        }
        editor = EditorModel(photo: photo, recentEdit: edit, recentEdits: store)
    }

    private func deleteChosenEdit() {
        guard let edit = editToDelete else { return }
        try? store.delete(edit)
        editToDelete = nil
        recentEdits = store.all()
    }
}
