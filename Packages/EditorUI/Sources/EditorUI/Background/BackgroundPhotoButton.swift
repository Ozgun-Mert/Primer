import PhotosUI
import SwiftUI

/// Photo: opens Apple's photo picker, and the photo tapped there goes behind the people. In
/// UI tests, a list with the computer-made photo stands in for the picker, which a test can't
/// reach.
struct BackgroundPhotoButton: View {
    let model: EditorModel
    let isChosen: Bool

    @State private var pickedItem: PhotosPickerItem?
    @State private var isShowingTestPhotos = false

    var body: some View {
        #if DEBUG
            if let testPhoto = TestLaunch.backgroundPhoto() {
                Button {
                    isShowingTestPhotos = true
                } label: {
                    ChoiceLabel(name: "Photo", isChosen: isChosen)
                }
                .buttonStyle(.bordered)
                .accessibilityAddTraits(isChosen ? .isSelected : [])
                .confirmationDialog(
                    Text("Photo", bundle: .module), isPresented: $isShowingTestPhotos
                ) {
                    Button {
                        Task { await model.useBackgroundPhoto(testPhoto) }
                    } label: {
                        // Only test builds show this, so it isn't translated.
                        Text(verbatim: "Computer-made photo")
                    }
                }
            } else {
                picker
            }
        #else
            picker
        #endif
    }

    private var picker: some View {
        PhotosPicker(
            selection: $pickedItem, matching: .images,
            // Apple then hands over the original file instead of a converted copy.
            preferredItemEncoding: .current
        ) {
            ChoiceLabel(name: "Photo", isChosen: isChosen)
        }
        .buttonStyle(.bordered)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
        .onChange(of: pickedItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    await model.useBackgroundPhoto(data)
                }
                pickedItem = nil
            }
        }
    }
}
