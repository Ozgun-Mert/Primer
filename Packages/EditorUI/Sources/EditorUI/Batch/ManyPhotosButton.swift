import PhotosUI
import SwiftUI

/// Edit many photos: opens Apple's photo picker for up to 50 photos at once.
struct ManyPhotosButton: View {
    /// Called with the chosen photos, each opened only when it is needed.
    let chosen: ([@Sendable () async throws -> Data]) -> Void

    @State private var items: [PhotosPickerItem] = []

    var body: some View {
        PhotosPicker(
            selection: $items, maxSelectionCount: BatchModel.largestCount,
            selectionBehavior: .ordered, matching: .images,
            // Apple then hands over the original files instead of converted copies.
            preferredItemEncoding: .current
        ) {
            Text("Edit many photos", bundle: .module)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .onChange(of: items) { _, picked in
            guard !picked.isEmpty else { return }
            chosen(
                picked.map { item in
                    { @Sendable in
                        guard let data = try await item.loadTransferable(type: Data.self) else {
                            throw CouldNotLoad()
                        }
                        return data
                    }
                })
            items = []
        }
    }
}

/// Apple's picker gave no file for a photo.
struct CouldNotLoad: Error {}
