import SwiftUI

/// Buttons side by side that wrap onto more lines, so every choice is on screen at once. A row
/// that scrolls sideways hides choices at the edge, where people don't see them and the
/// accessibility audit can't check them. With very large text, the grid scrolls up and down
/// inside a limited height, so the photo keeps its place.
struct ChoiceGrid<Content: View>: View {
    @ViewBuilder let content: Content

    /// The narrowest a button may get, growing with the text size.
    @ScaledMetric(relativeTo: .body) private var narrowest = 96.0

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        if textSize.isAccessibilitySize {
            ScrollView {
                grid
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(maxHeight: 220)
        } else {
            grid
        }
    }

    private var grid: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: narrowest), spacing: 8)], spacing: 8) {
            content
        }
        .padding(.horizontal)
    }
}
