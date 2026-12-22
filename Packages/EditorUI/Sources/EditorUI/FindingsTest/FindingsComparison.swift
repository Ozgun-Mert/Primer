#if DEBUG
    import SwiftUI

    /// The two face requests side by side on wide screens, and one above the other on narrow ones.
    struct FindingsComparison: View {
        let result: FindingsTestResult
        let showsPersonMask: Bool

        var body: some View {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: 12) { panels }
                VStack(spacing: 24) { panels }
            }
        }

        @ViewBuilder private var panels: some View {
            FindingsPanel(
                title: Text("Older face request", bundle: .module),
                result: result,
                findings: result.recording.olderFaceRequest,
                showsPersonMask: showsPersonMask
            )
            FindingsPanel(
                title: Text("Newer face request", bundle: .module),
                result: result,
                findings: result.recording.newerFaceRequest,
                showsPersonMask: showsPersonMask
            )
        }
    }
#endif
