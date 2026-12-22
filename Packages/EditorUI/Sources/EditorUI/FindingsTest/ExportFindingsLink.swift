#if DEBUG
    import EditCore
    import SwiftUI

    /// Shares what both face requests found as a file, without the photo.
    ///
    /// The owner sends these files to the repository, where tests use them as recorded findings.
    struct ExportFindingsLink: View {
        let recording: RecordedFindings

        var body: some View {
            ShareLink(
                item: RecordedFindingsFile(recording: recording),
                preview: SharePreview(String(localized: "Recorded positions", bundle: .module))
            ) {
                Label {
                    Text("Export positions", bundle: .module)
                } icon: {
                    Image(systemName: "square.and.arrow.up")
                }
                .frame(minHeight: 44)
            }
            .buttonStyle(.bordered)
            .accessibilityHint(hint)
        }

        private var hint: Text {
            Text("Shares the positions only, without the photo", bundle: .module)
        }
    }
#endif
