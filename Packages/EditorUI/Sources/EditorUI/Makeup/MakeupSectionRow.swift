import SwiftUI

/// The Face tool's choice of row, from Looks to Eyebrows, as one menu, with Spots beside it
/// because removing a pimple should take only three taps.
///
/// Ten buttons on the screen at once left too little room for the photo on iPhone, and a row
/// that scrolls sideways cuts buttons at the edge, where people miss them and the accessibility
/// audit can't measure them. A menu shows every row by name and takes one line.
struct MakeupSectionRow: View {
    let model: EditorModel

    var body: some View {
        // With very large text, the menu and Spots go on two lines instead of squeezing.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                menu
                spotsButton
            }
            VStack(alignment: .leading, spacing: 8) {
                menu
                spotsButton
            }
        }
        .padding(.horizontal)
    }

    private var menu: some View {
        Picker(selection: section) {
            ForEach(MakeupSection.allCases, id: \.self) { section in
                Text(section.name, bundle: .module).tag(section)
            }
        } label: {
            Text("Part of the face", bundle: .module)
        }
        .pickerStyle(.menu)
        .frame(minHeight: 44, alignment: .leading)
        .accessibilityIdentifier("Face part")
    }

    private var section: Binding<MakeupSection> {
        Binding {
            model.makeupSession.section
        } set: { section in
            model.makeupSession.section = section
        }
    }

    private var spotsButton: some View {
        let isOpen = model.makeupSession.section == .spots
        return Button {
            model.makeupSession.section = .spots
        } label: {
            HStack(spacing: 6) {
                if isOpen { Image(systemName: "checkmark") }
                Text("Spots", bundle: .module)
            }
            .frame(minWidth: 44, minHeight: 44)
            // The menu beside it takes the rest of the line, never the room for this word.
            .fixedSize(horizontal: true, vertical: false)
        }
        .buttonStyle(.bordered)
        .layoutPriority(1)
        .accessibilityAddTraits(isOpen ? .isSelected : [])
    }
}
