import EditCore
import SwiftUI

/// A named slider for one number in the recipe. A moving slider is drawn at once and becomes
/// one step for Undo when the finger lifts. VoiceOver moves sliders in steps without a finger,
/// and each of its steps is kept at once.
struct RecipeSlider: View {
    let model: EditorModel
    let name: LocalizedStringKey
    let range: ClosedRange<Double>
    let value: WritableKeyPath<EditRecipe, Double>

    @State private var isMoving = false

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(name, bundle: .module)
                .font(.callout)
            Slider(
                value: binding, in: range,
                onEditingChanged: { moving in
                    isMoving = moving
                    if !moving { model.finishSliding() }
                }
            )
            .frame(minHeight: 44)
            .accessibilityLabel(Text(name, bundle: .module))
        }
    }

    private var binding: Binding<Double> {
        Binding {
            model.shownRecipe[keyPath: value]
        } set: { newValue in
            var recipe = model.shownRecipe
            recipe[keyPath: value] = EditorModel.snapped(newValue)
            if isMoving {
                model.slide(to: recipe)
            } else {
                model.change(to: recipe)
            }
        }
    }
}
