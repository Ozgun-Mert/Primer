import EditCore
import SwiftUI

/// The background tool: None, Blur, Colour or Photo, with a strength slider for the blur and
/// the colours to choose from. The chosen ones have a tick, so colour is not the only sign.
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
                    choiceButton("None", isChosen: model.backgroundChoice == nil) {
                        model.chooseBackground(nil)
                    }
                    choiceButton("Blur", isChosen: model.backgroundChoice == .blur) {
                        model.chooseBackground(.blur)
                    }
                    choiceButton("Colour", isChosen: isColour) {
                        if !isColour { model.chooseBackground(.colour(.white)) }
                    }
                    // Another photo is kept next to a recent edit, which a batch or Apple's
                    // Photos app doesn't have.
                    if model.recentEdit != nil {
                        BackgroundPhotoButton(model: model, isChosen: isPhoto)
                    }
                }
                details
            }
        }
    }

    @ViewBuilder private var details: some View {
        if model.backgroundChoice == .blur {
            RecipeSlider(
                model: model, name: "Blur strength", range: 0...1, value: \.background.blurStrength
            )
            .padding(.horizontal)
        } else if isColour {
            BackgroundColourGrid(model: model)
        }
        if model.backgroundSession.couldNotOpenPhoto {
            explanation("This photo couldn't be opened. Choose a HEIC, JPEG or PNG photo.")
        }
    }

    private var isColour: Bool {
        if case .colour = model.backgroundChoice { true } else { false }
    }

    private var isPhoto: Bool {
        if case .photo = model.backgroundChoice { true } else { false }
    }

    private func explanation(_ text: LocalizedStringKey) -> some View {
        Text(text, bundle: .module)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal)
    }

    private func choiceButton(
        _ name: LocalizedStringKey, isChosen: Bool, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            ChoiceLabel(name: name, isChosen: isChosen)
        }
        .buttonStyle(.bordered)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

/// A choice's name, with a tick when it is chosen.
struct ChoiceLabel: View {
    let name: LocalizedStringKey
    let isChosen: Bool

    var body: some View {
        HStack(spacing: 6) {
            if isChosen {
                Image(systemName: "checkmark")
            }
            Text(name, bundle: .module)
        }
        .frame(maxWidth: .infinity, minHeight: 44)
    }
}
