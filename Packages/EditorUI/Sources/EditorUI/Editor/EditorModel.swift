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

    /// The tool whose controls are open below the photo, or nil.
    var openTool: EditorTool?

    /// True while the crop tool is open.
    var isCropping: Bool {
        openTool == .crop
    }

    /// The recipe with a slider that is still moving, or nil. It is drawn, but becomes an undo
    /// step only when the finger lifts.
    var draftRecipe: EditRecipe?

    /// Auto's correction, worked out once, so a second tap switches it back on at once.
    var measuredAuto: AutoEdit?

    /// True while a preview is being drawn.
    private(set) var isDrawingPreview = false

    /// The newest recipe that waits to be drawn. While a slider moves, only the newest position
    /// is drawn next and every older one is skipped, so the screen keeps up with the finger.
    @ObservationIgnored private var waitingRecipe: EditRecipe?

    /// What the crop tool needs: the whole photo and what Vision found in it.
    var cropSession = CropSession()

    /// What the makeup tool shows: the chosen face and part.
    var makeupSession = MakeupSession()

    /// What the background tool knows.
    var backgroundSession = BackgroundSession()

    /// What the remove tool knows.
    var removeSession = RemoveSession()

    @ObservationIgnored let renderer: Renderer

    /// Where the edit is kept for later, or nil if it couldn't be kept.
    @ObservationIgnored private(set) var recentEdit: RecentEdit?
    @ObservationIgnored let recentEdits: RecentEditsStore

    /// Opens a photo as a new edit, or continues a recent one with its recipe.
    init(photo: PhotoFile, recentEdit: RecentEdit?, recentEdits: RecentEditsStore) {
        self.photo = photo
        self.recentEdit = recentEdit
        self.recentEdits = recentEdits
        history = EditHistory(startingWith: recentEdit?.recipe ?? EditRecipe())
        #if DEBUG
            renderer = Renderer(foregroundFinder: TestLaunch.foregroundFinder() ?? .vision)
        #else
            renderer = Renderer()
        #endif
    }

    /// What the screen shows right now: the edit, or the original while comparing.
    var shownPicture: CGImage? {
        isComparing ? originalPreview : preview
    }

    /// Draws the edit and the original for the screen.
    func drawPreviews() async {
        // Looking for faces early lets a tap on the lips open lipstick at once.
        startLookingForPeople()
        await loadBackgroundPhoto()
        let side = Self.previewSide
        preview = await renderer.preview(of: photo, with: history.current, longestSide: side)
        originalPreview = await renderer.preview(of: photo, with: EditRecipe(), longestSide: side)
    }

    /// The point of the whole upright photo under a point of the shown edit, which may be
    /// cropped. Faces and the background are found on the whole photo.
    func photoPosition(ofShown position: Position) -> Position {
        guard !isComparing, let area = history.current.crop.area else { return position }
        return Position(x: area.x + position.x * area.width, y: area.y + position.y * area.height)
    }

    /// The upright photo's size in pixels, which the crop is measured on.
    var photoSize: PixelSize {
        PixelSize(width: photo.header.uprightWidth, height: photo.header.uprightHeight)
    }

    /// Makes a change that Undo can take back, and draws it.
    func change(to recipe: EditRecipe) {
        guard recipe != history.current else { return }
        history.record(recipe)
        redraw()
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

    /// Every change goes straight into the recent edit, so nothing is lost if the app closes.
    private func keepForLater() {
        guard var edit = recentEdit, edit.recipe != history.current else { return }
        edit.recipe = history.current
        edit.changed = Date()
        recentEdit = edit
        // If this fails, the edit can't be continued later, but editing still works.
        try? recentEdits.save(edit)
    }

    private func redraw() {
        keepForLater()
        draw(history.current)
    }

    /// Draws a recipe for the screen, such as one with a slider that is still moving.
    func draw(_ recipe: EditRecipe) {
        waitingRecipe = recipe
        guard !isDrawingPreview else { return }
        isDrawingPreview = true
        Task {
            while let next = waitingRecipe {
                waitingRecipe = nil
                let side = Self.previewSide
                preview = await renderer.preview(of: photo, with: next, longestSide: side)
            }
            isDrawingPreview = false
        }
    }
}

/// The tools that open their controls below the photo.
enum EditorTool {
    case crop
    case light
    case filters
    case face
    case background
    case remove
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
