import EditCore
import SwiftUI

/// The row of shapes below the photo. The chosen one has a tick, so colour is not the only sign.
struct CropShapePicker: View {
    let model: EditorModel

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(CropChoice.socialMedia + [.original], id: \.self) { choice in
                    shapeButton(choice)
                }
            }
            .padding(.horizontal)
        }
        .scrollIndicators(.hidden)
    }

    private func shapeButton(_ choice: CropChoice) -> some View {
        let isChosen = isChosen(choice)
        return Button {
            Task { await model.crop(to: choice) }
        } label: {
            HStack(spacing: 6) {
                if isChosen {
                    Image(systemName: "checkmark")
                }
                VStack(spacing: 2) {
                    Text(choice.name, bundle: .module)
                    if let ratio = choice.ratio {
                        Text(verbatim: ratio).font(.caption)
                    }
                }
            }
            .frame(minWidth: 44, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .accessibilityLabel(Text(choice.name, bundle: .module))
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }

    private func isChosen(_ choice: CropChoice) -> Bool {
        guard let current = model.cropChoice else { return choice == .original }
        return current == choice
    }
}
