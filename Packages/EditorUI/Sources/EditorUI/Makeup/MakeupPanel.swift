import EditCore
import SwiftUI

/// The makeup tool: a row of parts, then the named shades of the chosen part with None, and a
/// strength slider for the chosen shade. The chosen ones have a tick, so colour is not the only
/// sign.
struct MakeupPanel: View {
    let model: EditorModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let message {
                Text(message, bundle: .module)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal)
            } else {
                sectionRow
                shades
            }
        }
    }

    /// What stops makeup, if anything: no face, an ID photo, or a turned or covered face.
    private var message: LocalizedStringKey? {
        if !model.shownRecipe.allowsRetouching {
            return "ID photos must show the face as it is, so makeup is off."
        }
        if model.makeupSession.foundNoFace {
            return "Primer can't find a face. Use a photo that faces the camera."
        }
        return nil
    }

    private var sectionRow: some View {
        ChoiceGrid {
            ForEach(MakeupSection.allCases, id: \.self) { section in
                sectionButton(section)
            }
        }
    }

    private func sectionButton(_ section: MakeupSection) -> some View {
        let isOpen = model.makeupSession.section == section
        return Button {
            model.makeupSession.section = section
        } label: {
            HStack(spacing: 6) {
                if isOpen { Image(systemName: "checkmark") }
                Text(section.name, bundle: .module)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .accessibilityAddTraits(isOpen ? .isSelected : [])
    }

    @ViewBuilder private var shades: some View {
        switch model.makeupSession.section {
        case .looks:
            MakeupLooksRow(model: model)
        case .part(let part):
            if let problem = model.makeupProblem(for: part) {
                Text(problem.explanation, bundle: .module)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal)
            } else {
                MakeupShadesRow(model: model, part: part)
            }
        }
        if model.makeupSession.faceCount > 1 {
            Text("Tap a face on the photo to choose it.", bundle: .module)
                .font(.callout)
                .padding(.horizontal)
        }
    }
}

/// The named shades of one part, with None and a strength slider.
struct MakeupShadesRow: View {
    let model: EditorModel
    let part: MakeupPart

    var body: some View {
        VStack(spacing: 8) {
            ChoiceGrid {
                shadeButton(nil)
                ForEach(MakeupShades.shades(for: part)) { shade in
                    shadeButton(shade)
                }
            }
            if let face = model.makeupSession.face, model.chosenShade(for: part) != nil {
                RecipeSlider(
                    model: model, name: "Strength", range: 0...1,
                    value: \.makeup[strength: face, part]
                )
                .padding(.horizontal)
            }
        }
    }

    private func shadeButton(_ shade: MakeupShade?) -> some View {
        let isChosen = model.chosenShade(for: part) == shade
        return Button {
            model.choose(shade, for: part)
        } label: {
            HStack(spacing: 6) {
                if isChosen {
                    Image(systemName: "checkmark")
                } else if let shade {
                    // An image beside the words, not a shape, keeps the swatch out of the
                    // words' own area, where the contrast of the words is measured. The ring
                    // in the text colour keeps light shades visible on the light button.
                    ZStack {
                        Image(systemName: "circle.fill")
                            .foregroundStyle(shade.swatch)
                        Image(systemName: "circle")
                            .foregroundStyle(.primary)
                    }
                    .accessibilityHidden(true)
                }
                Text(shade?.name ?? "None", bundle: .module)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.bordered)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

extension MakeupSection {
    var name: LocalizedStringKey {
        switch self {
        case .looks: "Looks"
        case .part(let part): part.name
        }
    }
}
