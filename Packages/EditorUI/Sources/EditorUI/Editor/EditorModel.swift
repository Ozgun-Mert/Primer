import CoreGraphics
import EditCore
import Foundation
import Observation
import PhotoEngine

/// The open edit: the photo, its recipe with undo and redo, and what the screen shows.
///
/// Views show its state and call its functions. They never touch pixels.
@MainActor
@Observable
final class EditorModel {
    /// Sharp enough for an iPad or Mac screen, small enough to draw quickly.
    static let previewSide = 2_048

    /// The photo as the user picked it.
    let photo: PhotoFile

    /// The current recipe, and the recipes that undo and redo step through.
    private(set) var history: EditHistory

    /// The photo drawn with the current recipe.
    private(set) var preview: CGImage?

    /// The photo drawn with no changes, for comparing.
    private(set) var originalPreview: CGImage?

    /// True while the screen shows the original instead of the edit.
    var isComparing = false

    /// How far saving has got.
    private(set) var saving = SaveProgress.notStarted

    @ObservationIgnored private let renderer = Renderer()

    /// Opens a photo, with an empty recipe or the recipe of an edit that is continued.
    init(photo: PhotoFile, recipe: EditRecipe = EditRecipe()) {
        self.photo = photo
        history = EditHistory(startingWith: recipe)
    }

    /// What the screen shows right now: the edit, or the original while comparing.
    var shownPicture: CGImage? {
        isComparing ? originalPreview : preview
    }

    /// Draws the edit and the original for the screen.
    func drawPreviews() async {
        let side = Self.previewSide
        preview = await renderer.preview(of: photo, with: history.current, longestSide: side)
        originalPreview = await renderer.preview(of: photo, with: EditRecipe(), longestSide: side)
    }

    /// Takes back the last change.
    func undo() {
        history.undo()
        redraw()
    }

    /// Brings back the last change that was taken back.
    func redo() {
        history.redo()
        redraw()
    }

    /// Draws the finished photo at full size, adds it to Photos, and keeps a copy to share.
    func save() async {
        saving = .inProgress
        do {
            let file = try await renderer.finishedFile(of: photo, with: history.current)
            try await PhotoLibrary.add(file)
            saving = .saved(shareable: SharedCopy.write(file, format: photo.format))
        } catch is PhotoLibrary.AccessRefused {
            saving = .refusedByUser
        } catch {
            saving = .failed
        }
    }

    /// Goes back to editing after the user has seen how saving went.
    func finishSaving() {
        saving = .notStarted
    }

    private func redraw() {
        Task {
            let side = Self.previewSide
            preview = await renderer.preview(of: photo, with: history.current, longestSide: side)
        }
    }
}

/// How far saving has got.
enum SaveProgress: Equatable {
    case notStarted
    case inProgress
    /// Saved to Photos. The copy for sharing is missing if it couldn't be written.
    case saved(shareable: URL?)
    /// The user hasn't allowed Primer to add photos.
    case refusedByUser
    case failed
}
