import PhotoEngine
import PhotosUI
import SwiftUI

/// The first screen: one large button that opens Apple's photo picker, and the editor once a
/// photo is chosen.
public struct StartScreen: View {
    @State private var chosenPhoto: PhotosPickerItem?
    @State private var editor: EditorModel?
    @State private var isOpening = false
    @State private var couldNotOpen = false

    /// Wide enough for a thumb, narrow enough that the button doesn't stretch across a Mac window.
    private let largestButtonWidth = 400.0

    /// Creates the first screen.
    public init() {}

    public var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                choosePhotoButton
                if isOpening {
                    ProgressView { Text("Opening the photo", bundle: .module) }
                }
                if couldNotOpen {
                    couldNotOpenText.multilineTextAlignment(.center)
                }
                #if DEBUG
                    // Test builds also offer the check of Apple's face detection from milestone 1.
                    NavigationLink {
                        FindingsTestScreen()
                    } label: {
                        Text("Test face detection", bundle: .module)
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.bordered)
                #endif
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationDestination(isPresented: isEditing) {
                if let editor {
                    EditorScreen(model: editor) { self.editor = nil }
                }
            }
        }
        .onChange(of: chosenPhoto) { _, item in
            guard let item else { return }
            Task { await open(item) }
        }
        .task { openTestPictureIfAsked() }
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
                .frame(maxWidth: largestButtonWidth, minHeight: 44)
                // White on the light accent colour, black on the dark one, for strong contrast.
                .foregroundStyle(.background)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.extraLarge)
    }

    private var couldNotOpenText: Text {
        Text("This photo can't be opened. Primer opens HEIC, JPEG and PNG photos.", bundle: .module)
    }

    private var isEditing: Binding<Bool> {
        Binding {
            editor != nil
        } set: { isShown in
            if !isShown { editor = nil }
        }
    }

    private func open(_ item: PhotosPickerItem) async {
        isOpening = true
        couldNotOpen = false
        defer {
            isOpening = false
            chosenPhoto = nil
        }
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else {
                throw UnreadablePhoto()
            }
            editor = EditorModel(photo: try PhotoFile(data: data))
        } catch {
            couldNotOpen = true
        }
    }

    /// UI tests start the app with this argument to open a computer-made photo, because
    /// they can't use Apple's photo picker.
    private func openTestPictureIfAsked() {
        #if DEBUG
            guard ProcessInfo.processInfo.arguments.contains("-openTestPicture"),
                let data = TestPicture.jpeg(),
                let photo = try? PhotoFile(data: data)
            else { return }
            editor = EditorModel(photo: photo)
        #endif
    }
}
