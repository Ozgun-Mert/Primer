import SwiftUI

/// What the Spots row says: tap each spot, and how many are gone so far.
struct SpotsHint: View {
    let model: EditorModel

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Tap each spot on the photo to remove it.", bundle: .module)
            if count > 0 {
                Text("Spots removed: \(count)", bundle: .module)
                    .accessibilityAddTraits(.updatesFrequently)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal)
    }

    private var count: Int {
        model.shownRecipe.retouch.spots.count
    }
}
