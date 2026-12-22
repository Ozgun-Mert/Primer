import PhotosUI
import SwiftUI

/// The first screen: one large button that opens Apple's photo picker.
public struct StartScreen: View {
    /// The photo the user picked. The editor that opens it comes with task 2.3.
    @State private var chosenPhoto: PhotosPickerItem?

    /// Wide enough for a thumb, narrow enough that the button doesn't stretch across a Mac window.
    private let largestButtonWidth = 400.0

    /// Creates the first screen.
    public init() {}

    public var body: some View {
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
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.extraLarge)
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
