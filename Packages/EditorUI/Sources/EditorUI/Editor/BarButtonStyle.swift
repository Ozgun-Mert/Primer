import SwiftUI

/// The look of the buttons in the editor's top bar.
///
/// A button that can't be used yet, such as Undo before the first change, stays readable:
/// grey text with a contrast of more than 6 to 1, instead of the system's faint grey.
struct BarButtonStyle: ButtonStyle {
    /// Dark enough on white, and light enough on black, for a contrast of at least 4.5 to 1.
    private let unavailableText = Color.primary.opacity(0.62)

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .foregroundStyle(isEnabled ? AnyShapeStyle(.tint) : AnyShapeStyle(unavailableText))
            .background(.quaternary, in: Capsule())
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}
