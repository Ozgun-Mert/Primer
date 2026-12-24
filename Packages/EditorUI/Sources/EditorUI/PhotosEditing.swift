import EditCore
import Foundation
import PhotoEngine
import SwiftUI

/// Primer's editor inside Apple's Photos app. Photos keeps the original and shows its own
/// Cancel and Done, so the editor shows only Undo and Redo at the top.
@MainActor
public final class PhotosEditing {
    private let model: EditorModel

    /// Opens a photo from Photos, continuing an earlier edit if Photos stored one. Returns
    /// nil for a file Primer can't open.
    public init?(photo data: Data, continuing recipe: EditRecipe?) {
        guard let photo = try? PhotoFile(data: data) else { return nil }
        // Photos keeps the edit, so no recent edit is kept on the side.
        model = EditorModel(photo: photo, recentEdit: nil, recentEdits: .onThisDevice())
        if let recipe { model.change(to: recipe) }
    }

    /// The editor's screen.
    public var screen: some View {
        EditorScreen(model: model, place: .photos) {}
    }

    /// The edit as it is now, which Photos stores next to the photo.
    public var recipe: EditRecipe {
        model.history.current
    }

    /// True when leaving would lose a change, so Photos asks first.
    public var hasChanges: Bool {
        !recipe.changesNothing
    }

    /// The finished photo at full size, in the format with the given type identifier, such
    /// as HEIC or JPEG, which Photos asks for.
    public func finishedFile(typeIdentifier: String) async throws -> Data {
        try await model.renderer.finishedFile(
            of: model.photo, with: recipe, format: PhotoFormat(typeIdentifier: typeIdentifier))
    }
}
