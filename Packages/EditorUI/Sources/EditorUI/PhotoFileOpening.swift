import SwiftUI
import UniformTypeIdentifiers

/// File, Open a Photo, and a photo dragged into the window, for the Mac and for iPads.
struct PhotoFileOpening: ViewModifier {
    /// False while an editor is open, so the menu item is greyed out.
    let isEnabled: Bool

    /// Called with the file's bytes, or with nil when the file couldn't be read.
    let open: (Data?) -> Void

    @State private var isChoosingFile = false

    func body(content: Content) -> some View {
        content
            .fileImporter(isPresented: $isChoosingFile, allowedContentTypes: [.image]) { result in
                guard case .success(let file) = result else { return }
                open(Self.contents(of: file))
            }
            .dropDestination(for: Data.self) { files, _ in
                guard let data = files.first else { return false }
                open(data)
                return true
            }
            .focusedSceneValue(\.openPhoto, isEnabled ? { isChoosingFile = true } : nil)
    }

    /// The bytes of a file chosen in the file window, which may lie outside Primer's folder.
    private static func contents(of file: URL) -> Data? {
        let isAllowed = file.startAccessingSecurityScopedResource()
        defer { if isAllowed { file.stopAccessingSecurityScopedResource() } }
        return try? Data(contentsOf: file)
    }
}
