import SwiftUI

/// Tells the user that the photo is in Photos, and offers to share it.
struct SavedConfirmation: View {
    let shareable: URL?
    let done: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.circle.fill")
                .font(.largeTitle)
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
            Text("Saved to Photos", bundle: .module)
                .font(.title2.weight(.semibold))
            Text("Your original photo stays as it was.", bundle: .module)
                .multilineTextAlignment(.center)
            if let shareable {
                ShareLink(item: shareable) {
                    Label {
                        Text("Share", bundle: .module)
                    } icon: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .frame(minHeight: 44)
                    .foregroundStyle(.background)
                }
                .buttonStyle(.borderedProminent)
            }
            Button(action: done) {
                Text("Done", bundle: .module).frame(minHeight: 44)
            }
            .buttonStyle(.bordered)
        }
        .padding(24)
        .presentationDetents([.medium, .large])
    }
}
