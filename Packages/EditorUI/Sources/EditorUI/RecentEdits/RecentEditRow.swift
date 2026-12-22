import EditCore
import PhotoEngine
import SwiftUI

/// One recent edit on the first screen: a small picture and the time, to continue it, and a
/// Delete button.
struct RecentEditRow: View {
    /// Large enough to recognise the photo, small enough to draw many quickly.
    private static let thumbnailSide = 160

    let edit: RecentEdit
    let store: RecentEditsStore
    let open: () -> Void
    let delete: () -> Void

    @State private var thumbnail: CGImage?

    var body: some View {
        HStack(spacing: 12) {
            Button(action: open) {
                HStack(spacing: 12) {
                    picture
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Continue editing", bundle: .module).font(.headline)
                        Text(edit.changed.formatted(date: .abbreviated, time: .shortened))
                    }
                    Spacer(minLength: 0)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Button(action: delete) {
                Label {
                    Text("Delete", bundle: .module)
                } icon: {
                    Image(systemName: "trash")
                }
                .frame(minHeight: 44)
            }
            .buttonStyle(.bordered)
        }
        .task(id: edit.id) { await drawThumbnail() }
    }

    @ViewBuilder private var picture: some View {
        if let thumbnail {
            Image(decorative: thumbnail, scale: 1)
                .resizable()
                .scaledToFill()
                .frame(width: 64, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 8))
        } else {
            RoundedRectangle(cornerRadius: 8)
                .fill(.quaternary)
                .frame(width: 64, height: 64)
        }
    }

    private func drawThumbnail() async {
        let edit = edit
        let store = store
        let side = Self.thumbnailSide
        // Reading the original and shrinking it happen away from the screen.
        thumbnail = await Task.detached {
            guard let original = try? store.original(of: edit) else { return nil }
            return PreviewPicture.upright(of: original, longestSide: side)
        }.value
    }
}
