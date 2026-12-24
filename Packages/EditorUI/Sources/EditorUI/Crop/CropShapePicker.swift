import EditCore
import SwiftUI

/// The groups of shapes and, below them, the shapes of the open group. The chosen ones have a
/// tick, so colour is not the only sign.
struct CropShapePicker: View {
    let model: EditorModel

    /// The screen's size in pixels, for the wallpaper shape.
    let screen: PixelSize?

    @State private var group: CropGroup?

    var body: some View {
        VStack(spacing: 8) {
            row {
                ForEach(CropGroup.allCases, id: \.self) { group in
                    tickButton(group.name, isChosen: group == openGroup) {
                        self.group = group
                    }
                }
            }
            row {
                ForEach(openGroup.choices(screen: screen), id: \.self) { choice in
                    tickButton(choice.name, detail: choice.ratio, isChosen: isChosen(choice)) {
                        Task { await model.crop(to: choice) }
                    }
                }
            }
        }
    }

    /// The group the user opened, or else the group of the chosen shape.
    private var openGroup: CropGroup {
        group ?? CropGroup(of: model.cropChoice)
    }

    /// The choices of one line, which wrap onto more lines instead of scrolling sideways, so
    /// no choice is left half cut off at the edge.
    private func row(@ViewBuilder content: () -> some View) -> some View {
        ChoiceGrid(content: content)
    }

    private func tickButton(
        _ name: LocalizedStringKey, detail: String? = nil, isChosen: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if isChosen {
                    Image(systemName: "checkmark")
                }
                VStack(spacing: 2) {
                    Text(name, bundle: .module)
                    if let detail {
                        Text(verbatim: detail).font(.caption)
                    }
                }
            }
            .frame(minWidth: 44, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .accessibilityLabel(Text(name, bundle: .module))
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }

    private func isChosen(_ choice: CropChoice) -> Bool {
        guard let current = model.cropChoice else { return choice == .original }
        return current == choice
    }
}
