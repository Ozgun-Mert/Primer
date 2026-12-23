import EditCore
import SwiftUI

/// The six finished looks with None, and one strength slider for the chosen look.
struct MakeupLooksRow: View {
    let model: EditorModel

    var body: some View {
        VStack(spacing: 8) {
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    lookButton(nil)
                    ForEach(MakeupLooks.all) { look in
                        lookButton(look)
                    }
                }
                .padding(.horizontal)
            }
            .scrollIndicators(.hidden)
            if let face = model.makeupSession.face, model.chosenLook != nil {
                RecipeSlider(
                    model: model, name: "Strength", range: 0...1,
                    value: \.makeup[lookStrength: face]
                )
                .padding(.horizontal)
            }
        }
    }

    private func lookButton(_ look: MakeupLook?) -> some View {
        let isChosen = model.chosenLook == look
        return Button {
            model.choose(look)
        } label: {
            HStack(spacing: 6) {
                if isChosen {
                    Image(systemName: "checkmark")
                }
                Text(look?.name ?? "None", bundle: .module)
            }
            .frame(minWidth: 44, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

extension MakeupLook {
    /// The look's everyday name.
    var name: LocalizedStringKey {
        switch id {
        case "natural": "Natural"
        case "soft": "Soft"
        case "fresh": "Fresh"
        case "glam": "Glam"
        case "evening": "Evening"
        default: "Bold"
        }
    }
}
