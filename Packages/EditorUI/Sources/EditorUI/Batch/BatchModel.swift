import CoreGraphics
import EditCore
import Foundation
import Observation
import PhotoEngine

/// Many photos edited at once: the photos, the edit made on the first one, the photos adjusted
/// on their own, and how far saving has got.
@MainActor
@Observable
final class BatchModel {
    /// Primer takes at most this many photos at once, as the spec says.
    static let largestCount = 50

    /// The photos, in the order they were chosen.
    private(set) var entries: [BatchEntry]

    /// The editor that is open, on the first photo for the shared edit or on one photo alone.
    var editor: EditorModel?

    /// Which photo the open editor adjusts on its own, or nil for the shared edit.
    private(set) var adjusting: Int?

    /// The edit made on the first photo, which goes to all of them.
    private(set) var shared = EditRecipe()

    /// How far saving has got.
    private(set) var saving = BatchSaving.notStarted

    @ObservationIgnored private let save: @Sendable (Data) async throws -> Void
    @ObservationIgnored private let editorMaker: BatchEditor
    @ObservationIgnored private let store: RecentEditsStore
    @ObservationIgnored private var savingTask: Task<Void, Never>?

    /// Starts with the chosen photos, each opened only when it is needed.
    init(
        loads: [@Sendable () async throws -> Data], store: RecentEditsStore,
        save: @escaping @Sendable (Data) async throws -> Void = PhotoLibrary.add,
        editor: BatchEditor = BatchEditor(finder: VisionPeopleFinder(faceRequest: .older))
    ) {
        entries = loads.prefix(Self.largestCount).enumerated().map { index, load in
            BatchEntry(number: index + 1, load: load)
        }
        self.store = store
        self.save = save
        editorMaker = editor
    }

    /// Opens the editor on the first photo, for the edit that goes to all of them.
    func editShared() async {
        guard let first = entries.first, let photo = await open(first) else { return }
        let model = EditorModel(photo: photo, recentEdit: nil, recentEdits: store)
        model.change(to: shared)
        adjusting = nil
        editor = model
    }

    /// Opens the editor on one photo alone, starting from the shared edit as it suits it.
    func adjust(_ number: Int) async {
        guard let entry = entries.first(where: { $0.number == number }),
            let photo = await open(entry)
        else { return }
        var start = entry.adjusted
        if start == nil {
            start = await editorMaker.recipe(for: photo, with: BatchRecipe(from: shared))
        }
        let model = EditorModel(photo: photo, recentEdit: nil, recentEdits: store)
        model.change(to: start ?? EditRecipe())
        adjusting = number
        editor = model
    }

    /// Keeps what the open editor changed, for all photos or for the one it adjusted.
    func finishEditing() {
        guard let editor else { return }
        if let number = adjusting, let index = entries.firstIndex(where: { $0.number == number }) {
            entries[index].adjusted = editor.history.current
        } else {
            shared = editor.history.current
        }
        self.editor = nil
    }

    /// Opens, edits and saves every photo in turn.
    func saveAll() {
        let photos = entries.map { BatchPhoto(load: $0.load, adjusted: $0.adjusted) }
        let batch = BatchRecipe(from: shared)
        let total = entries.count
        saving = .inProgress(done: 0, total: total)
        let save = self.save
        let maker = editorMaker
        savingTask = Task {
            let results = await maker.run(photos, with: batch, save: save) { done in
                await MainActor.run { self.saving = .inProgress(done: done, total: total) }
            }
            let failed = results.enumerated().filter { !$0.element }.map { $0.offset + 1 }
            saving = .finished(saved: results.filter { $0 }.count, failed: failed)
        }
    }

    /// Stops saving after the photo that is being saved now.
    func cancelSaving() {
        savingTask?.cancel()
    }

    private func open(_ entry: BatchEntry) async -> PhotoFile? {
        guard let data = try? await entry.load() else { return nil }
        return try? PhotoFile(data: data)
    }
}

/// One of the chosen photos.
struct BatchEntry: Identifiable {
    /// Its place among the chosen photos, from 1, which names it on the screen.
    let number: Int

    /// Opens its file.
    let load: @Sendable () async throws -> Data

    /// The edit for this photo alone, if it was adjusted.
    var adjusted: EditRecipe?

    var id: Int { number }
}

/// How far saving many photos has got.
enum BatchSaving: Equatable {
    case notStarted
    case inProgress(done: Int, total: Int)
    /// Done, with the numbers of the photos that couldn't be saved.
    case finished(saved: Int, failed: [Int])
}
