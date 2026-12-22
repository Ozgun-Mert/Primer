#if DEBUG
    import EditCore
    import SwiftUI

    /// The photo with what one face request found drawn on top of it.
    struct FindingsPanel: View {
        /// Below this width two panels don't fit side by side, so they go one above the other.
        private let narrowestWidth = 300.0

        let title: Text
        let result: FindingsTestResult
        let findings: PhotoFindings
        let showsPersonMask: Bool

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                title.font(.headline)
                Text(
                    "Faces: \(findings.faces.count), people: \(findings.bodies.count)",
                    bundle: .module
                )
                Image(decorative: result.preview, scale: 1)
                    .resizable()
                    .scaledToFit()
                    .overlay { personMask }
                    .overlay { FindingsDrawing(findings: findings) }
            }
            .frame(minWidth: narrowestWidth)
            .accessibilityElement(children: .combine)
        }

        @ViewBuilder private var personMask: some View {
            if showsPersonMask, let mask = result.personMask {
                // Screen blending leaves the black part of the mask invisible.
                Image(decorative: mask, scale: 1)
                    .resizable()
                    .colorMultiply(.yellow)
                    .blendMode(.screen)
                    .opacity(0.6)
            }
        }
    }
#endif
