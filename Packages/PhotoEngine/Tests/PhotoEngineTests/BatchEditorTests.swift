import CoreGraphics
import EditCore
import Foundation
import ImageIO
import Testing
import os

@testable import PhotoEngine

/// Finds nothing, as on a photo without people, without asking Vision.
private struct NoPeople: PeopleFinder {
    func findings(in photo: Data) async throws -> PhotoFindings { PhotoFindings() }
}

/// Collects what the batch saves.
private actor SavedFiles {
    var files: [Data] = []
    func add(_ file: Data) { files.append(file) }
}

/// Task 9.1: one edit goes to many photos, one after the other.
struct BatchEditorTests {
    static func editor() -> BatchEditor {
        BatchEditor(finder: NoPeople(), foregroundFinder: ForegroundFinder { _ in nil })
    }

    static func warmer() -> BatchRecipe {
        var recipe = EditRecipe()
        recipe.light.warmth = 0.4
        return BatchRecipe(from: recipe)
    }

    @Test func brokenPhotoDoesNotStopTheRest() async throws {
        let good = try makeJPEG(width: 120, height: 90, orientation: .up)
        let photos = [
            BatchPhoto { good },
            BatchPhoto { Data("not a photo".utf8) },
            BatchPhoto { good },
        ]
        let saved = SavedFiles()
        let results = await Self.editor().run(
            photos, with: Self.warmer(), save: { await saved.add($0) }, progress: { _ in })
        #expect(results == [true, false, true])
        #expect(await saved.files.count == 2)
        for file in await saved.files {
            #expect(try PhotoFile(data: file).header.uprightWidth == 120, "Full size is kept")
        }
    }

    @Test func adjustedPhotoUsesItsOwnEdit() async throws {
        let photo = try makeJPEG(width: 120, height: 90, orientation: .up)
        var own = EditRecipe()
        own.crop = CropEdit(choice: .square, area: Area(x: 0, y: 0, width: 0.75, height: 1))
        let file = try await Self.editor().finishedFile(
            of: photo, with: Self.warmer(), adjusted: own)
        #expect(try PhotoFile(data: file).header.uprightWidth == 90)
    }

    @Test func memoryStaysLevelBecauseNoPhotoOutlivesItsTurn() async throws {
        let photo = try makeJPEG(width: 400, height: 300, orientation: .up)
        let made = MadeRenderers()
        let editor = BatchEditor(finder: NoPeople()) {
            let renderer = Renderer(foregroundFinder: ForegroundFinder { _ in nil })
            made.add(renderer)
            return renderer
        }
        let photos = (0..<5).map { _ in BatchPhoto { photo } }
        _ = await editor.run(photos, with: Self.warmer(), save: { _ in }, progress: { _ in })
        #expect(made.count == 5, "Every photo gets a renderer of its own")
        #expect(made.stillAlive == 0, "Nothing of a finished photo stays in memory")
    }
}

/// Keeps weak references to the renderers a batch made, to see that none stays.
private final class MadeRenderers: Sendable {
    private let list = OSAllocatedUnfairLock<[WeakRenderer]>(initialState: [])

    func add(_ renderer: Renderer) {
        list.withLock { $0.append(WeakRenderer(renderer: renderer)) }
    }

    var count: Int { list.withLock { $0.count } }
    var stillAlive: Int { list.withLock { $0.filter { $0.renderer != nil }.count } }
}

private struct WeakRenderer: Sendable {
    weak var renderer: Renderer?
}
