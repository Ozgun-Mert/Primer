import EditCore
import SwiftUI

/// The background tool: None or Blur, with a strength slider for the blur. The chosen one has
/// a tick, so colour is not the only sign.
struct BackgroundPanel: View {
    let model: EditorModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !model.shownRecipe.allowsRetouching {
                explanation("ID photos must keep their background as it is, so it can't change.")
            } else if model.backgroundSession.foundNothing {
                explanation(
                    "Primer can't find a person or a main object, so the background can't change."
                )
            } else {
                ChoiceGrid {
                    choiceButton(nil, name: "None")
                    choiceButton(.blur, name: "Blur")
                }
                if model.backgroundChoice == .blur {
                    RecipeSlider(
                        model: model, name: "Blur strength", range: 0...1,
                        value: \.background.blurStrength
                    )
                    .padding(.horizontal)
                }
            }
        }
    }

    private func explanation(_ text: LocalizedStringKey) -> some View {
        Text(text, bundle: .module)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal)
    }

    private func choiceButton(_ choice: BackgroundChoice?, name: LocalizedStringKey) -> some View {
        let isChosen = model.backgroundChoice == choice
        return Button {
            model.choose(choice)
        } label: {
            HStack(spacing: 6) {
                if isChosen {
                    Image(systemName: "checkmark")
                }
                Text(name, bundle: .module)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}
