import EditCore
import SwiftUI

/// The makeup tool: a row of parts, then the named shades of the chosen part with None, and a
/// strength slider for the chosen shade. The chosen ones have a tick, so colour is not the only
/// sign.
struct MakeupPanel: View {
    let model: EditorModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !model.shownRecipe.allowsRetouching {
                explanation(
                    "ID photos must show the face as it is, so makeup and retouching are off.")
            } else if model.makeupSession.foundNoFace {
                // Spots can be removed anywhere, so they stay when there is no face.
                explanation("Primer can't find a face. Use a photo that faces the camera.")
                SpotsHint(model: model)
            } else {
                sectionRow
                shades
            }
        }
    }

    private func explanation(_ text: LocalizedStringKey) -> some View {
        Text(text, bundle: .module)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal)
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
        case .spots:
            SpotsHint(model: model)
        case .skin:
            SkinSliders(model: model)
        case .teeth:
            TeethAndEyesRow(model: model, parts: [.teeth])
        case .eyes:
            TeethAndEyesRow(model: model, parts: [.brightEyes, .redEyes])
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

    /// A shade's button with its name, and its colour in a bar underneath. The colour stays
    /// outside the button, because inside it the audit measured the colour instead of the words
    /// and found light shades too faint.
    private func shadeButton(_ shade: MakeupShade?) -> some View {
        let isChosen = model.chosenShade(for: part) == shade
        return VStack(spacing: 4) {
            Button {
                model.choose(shade, for: part)
            } label: {
                HStack(spacing: 6) {
                    if isChosen {
                        Image(systemName: "checkmark")
                    }
                    Text(shade?.name ?? "None", bundle: .module)
                }
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered)
            .accessibilityAddTraits(isChosen ? .isSelected : [])
            Capsule()
                .fill(shade?.swatch ?? .clear)
                .frame(height: 8)
                .accessibilityHidden(true)
        }
    }
}

extension MakeupSection {
    var name: LocalizedStringKey {
        switch self {
        case .looks: "Looks"
        case .spots: "Spots"
        case .skin: "Skin"
        case .teeth: "Teeth"
        case .eyes: "Eyes"
        case .part(let part): part.name
        }
    }
}
