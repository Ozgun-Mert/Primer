import EditCore
import SwiftUI

/// The plain colours for the background, each a named button with its colour in a bar
/// underneath. The colour stays outside the button, so the accessibility audit measures the
/// words against the button and not against the colour.
struct BackgroundColourGrid: View {
    let model: EditorModel

    var body: some View {
        ChoiceGrid {
            ForEach(BackgroundColour.allCases, id: \.self) { colour in
                colourButton(colour)
            }
        }
    }

    private func colourButton(_ colour: BackgroundColour) -> some View {
        let isChosen = model.backgroundChoice == .colour(colour)
        return VStack(spacing: 4) {
            Button {
                model.chooseBackground(.colour(colour))
            } label: {
                ChoiceLabel(name: colour.name, isChosen: isChosen)
            }
            .buttonStyle(.bordered)
            .accessibilityAddTraits(isChosen ? .isSelected : [])
            Capsule()
                .fill(colour.swatch)
                .overlay(Capsule().strokeBorder(.secondary, lineWidth: 0.5))
                .frame(height: 8)
                .accessibilityHidden(true)
        }
    }
}

extension BackgroundColour {
    /// The colour's everyday name.
    var name: LocalizedStringKey {
        switch self {
        case .white: "White"
        case .lightGrey: "Light grey"
        case .cream: "Cream"
        case .skyBlue: "Sky blue"
        case .sageGreen: "Sage green"
        case .blushPink: "Blush pink"
        case .charcoal: "Charcoal"
        case .black: "Black"
        }
    }

    /// The colour as the screen shows it.
    var swatch: Color {
        Color(.sRGB, red: colour.red, green: colour.green, blue: colour.blue)
    }
}
