import EditCore
import SwiftUI

/// The eight filters and None, with a strength slider for the chosen filter. The chosen one
/// has a tick, so colour is not the only sign.
struct FiltersPanel: View {
    let model: EditorModel

    var body: some View {
        VStack(spacing: 8) {
            // The filters wrap onto more lines, because a row that scrolls sideways leaves a
            // filter half cut off at the edge, where the accessibility audit can't read it.
            ChoiceGrid {
                lookButton(nil)
                ForEach(FilterLook.allCases, id: \.self) { look in
                    lookButton(look)
                }
            }
            if model.shownRecipe.filter != nil {
                RecipeSlider(model: model, name: "Strength", range: 0...1, value: \.filterStrength)
                    .padding(.horizontal)
            }
        }
    }

    private func lookButton(_ look: FilterLook?) -> some View {
        let isChosen = model.shownRecipe.filter?.look == look
        return Button {
            var recipe = model.shownRecipe
            recipe.filter = look.map { FilterEdit(look: $0) }
            model.change(to: recipe)
        } label: {
            HStack(spacing: 6) {
                if isChosen {
                    Image(systemName: "checkmark")
                }
                Text(look?.name ?? "None", bundle: .module)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

extension FilterLook {
    /// The filter's everyday name.
    var name: LocalizedStringKey {
        switch self {
        case .vivid: "Vivid"
        case .faded: "Faded"
        case .retro: "Retro"
        case .warm: "Warm"
        case .cool: "Cool"
        case .blackAndWhite: "Black and white"
        case .strongBlackAndWhite: "Strong black and white"
        case .silver: "Silver"
        }
    }
}

extension EditRecipe {
    /// The chosen filter's strength, for the slider. Without a filter it reads 0 and ignores
    /// changes.
    var filterStrength: Double {
        get { filter?.strength ?? 0 }
        set { filter?.strength = newValue }
    }
}
