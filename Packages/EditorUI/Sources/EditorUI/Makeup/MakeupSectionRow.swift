import SwiftUI

/// The Face tool's rows, from Looks to Eyebrows, as one line of buttons that pages sideways.
///
/// Ten buttons wrapped onto lines left too little room for the photo on iPhone. On each page,
/// every button is either wholly on screen or wholly off it, so none is cut at the edge, where
/// people miss it and the accessibility audit can't measure it. The row moves to the open
/// section, for example after a tap on the mouth opens Teeth.
struct MakeupSectionRow: View {
    let model: EditorModel

    /// A button is at least this wide, growing with the text size, so wider screens show more.
    @ScaledMetric(relativeTo: .body) private var narrowest: CGFloat = 110

    private let spacing: CGFloat = 8

    var body: some View {
        ScrollViewReader { reader in
            ScrollView(.horizontal) {
                HStack(spacing: spacing) {
                    ForEach(MakeupSection.allCases, id: \.self) { section in
                        sectionButton(section)
                            .containerRelativeFrame(.horizontal) { length, _ -> CGFloat in
                                width(in: length)
                            }
                            .id(section)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .contentMargins(.horizontal, 16, for: .scrollContent)
            .scrollIndicators(.visible)
            .accessibilityIdentifier("Face rows")
            .onChange(of: model.makeupSession.section, initial: true) { _, section in
                reader.scrollTo(section, anchor: .leading)
            }
        }
    }

    /// The width of one button, so that a whole number of buttons fills the visible row.
    private func width(in length: CGFloat) -> CGFloat {
        let count = max(Int((length + spacing) / (narrowest + spacing)), 1)
        return (length - spacing * CGFloat(count - 1)) / CGFloat(count)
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
}
