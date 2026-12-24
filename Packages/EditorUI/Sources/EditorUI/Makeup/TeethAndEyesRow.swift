import EditCore
import SwiftUI

/// Whiten teeth, Brighten eyes and Fix red eyes: each a button that switches it on or off,
/// and a strength slider for the first two while they are on.
struct TeethAndEyesRow: View {
    let model: EditorModel
    let parts: [Part]

    /// The three switches, each with its place in the recipe.
    enum Part: CaseIterable {
        case teeth
        case brightEyes
        case redEyes

        var name: LocalizedStringKey {
            switch self {
            case .teeth: "Whiten teeth"
            case .brightEyes: "Brighten eyes"
            case .redEyes: "Fix red eyes"
            }
        }

        /// The amount in the recipe, or nil for the switch without a slider.
        var amount: WritableKeyPath<FaceRetouch, Double>? {
            switch self {
            case .teeth: \.whitenTeeth
            case .brightEyes: \.brightenEyes
            case .redEyes: nil
            }
        }
    }

    var body: some View {
        if let face = model.makeupSession.face {
            VStack(spacing: 8) {
                ChoiceGrid {
                    ForEach(parts, id: \.self) { part in
                        toggle(part, face: face)
                    }
                }
                ForEach(parts, id: \.self) { part in
                    if let amount = part.amount, isOn(part, face: face) {
                        RecipeSlider(
                            model: model, name: "Strength", range: 0...1,
                            value: Self.path(to: amount, of: face)
                        )
                        .padding(.horizontal)
                    }
                }
            }
        }
    }

    private func toggle(_ part: Part, face: FaceFindings) -> some View {
        let on = isOn(part, face: face)
        return Button {
            var recipe = model.history.current
            if let amount = part.amount {
                recipe.retouch[face][keyPath: amount] = on ? 0 : FaceRetouch.startAmount
            } else {
                recipe.retouch[face].fixRedEyes.toggle()
            }
            model.change(to: recipe)
        } label: {
            HStack(spacing: 6) {
                if on { Image(systemName: "checkmark") }
                Text(part.name, bundle: .module)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    /// Where a face's amount sits in the whole recipe, for its slider.
    private static func path(
        to amount: WritableKeyPath<FaceRetouch, Double>, of face: FaceFindings
    ) -> WritableKeyPath<EditRecipe, Double> {
        let retouch: WritableKeyPath<EditRecipe, FaceRetouch> = \.retouch[face]
        return retouch.appending(path: amount)
    }

    private func isOn(_ part: Part, face: FaceFindings) -> Bool {
        let retouch = model.shownRecipe.retouch[face]
        guard let amount = part.amount else { return retouch.fixRedEyes }
        return retouch[keyPath: amount] > 0
    }
}
