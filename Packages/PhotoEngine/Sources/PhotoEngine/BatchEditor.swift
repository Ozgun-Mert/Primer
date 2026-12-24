import EditCore
import Foundation

/// Uses one edit on many photos, one after the other. Each photo is opened, drawn at full size
/// and saved before the next is opened, so memory use stays level however many there are, and
/// a photo that can't be opened or saved doesn't stop the rest.
public struct BatchEditor: Sendable {
    /// Finds the faces and people of each photo, for its crop and makeup.
    let finder: any PeopleFinder

    /// Makes the renderer for one photo. Every photo gets one of its own, so nothing of the
    /// last photo, such as its masks or removals, stays in memory.
    let makeRenderer: @Sendable () -> Renderer

    /// Creates an editor that finds faces and the foreground with the given finders.
    public init(finder: any PeopleFinder, foregroundFinder: ForegroundFinder = .vision) {
        self.finder = finder
        makeRenderer = { Renderer(foregroundFinder: foregroundFinder) }
    }

    /// Creates an editor that makes its renderers the given way, for tests.
    init(finder: any PeopleFinder, makeRenderer: @escaping @Sendable () -> Renderer) {
        self.finder = finder
        self.makeRenderer = makeRenderer
    }

    /// The finished file of one photo with the edit, found again for this photo, or with the
    /// edit the user adjusted for this photo alone.
    public func finishedFile(of data: Data, with batch: BatchRecipe, adjusted: EditRecipe?)
        async throws -> Data
    {
        let photo = try PhotoFile(data: data)
        let recipe: EditRecipe
        if let adjusted {
            recipe = adjusted
        } else {
            recipe = await self.recipe(for: photo, with: batch)
        }
        return try await makeRenderer().finishedFile(of: photo, with: recipe)
    }

    /// The edit as it suits this photo: its own faces, crop and Auto.
    public func recipe(for photo: PhotoFile, with batch: BatchRecipe) async -> EditRecipe {
        let findings = (try? await finder.findings(in: photo.originalData)) ?? PhotoFindings()
        let size = PixelSize(width: photo.header.uprightWidth, height: photo.header.uprightHeight)
        let auto = batch.usesAuto ? AutoAnalysis.edit(for: photo) : nil
        return batch.recipe(for: findings, photo: size, auto: auto)
    }

    /// Opens, edits and saves each photo in turn, and tells after each one how many are done.
    /// The answer says for each photo whether it was saved.
    public func run(
        _ photos: [BatchPhoto], with batch: BatchRecipe,
        save: @Sendable (Data) async throws -> Void,
        progress: @Sendable (Int) async -> Void
    ) async -> [Bool] {
        var saved: [Bool] = []
        for photo in photos {
            guard !Task.isCancelled else { break }
            do {
                let file = try await finishedFile(
                    of: photo.load(), with: batch, adjusted: photo.adjusted)
                try await save(file)
                saved.append(true)
            } catch {
                saved.append(false)
            }
            await progress(saved.count)
        }
        return saved
    }
}

/// One photo of many: how to open it, which happens only when its turn comes, and the edit
/// the user adjusted for this photo alone, if any.
public struct BatchPhoto: Sendable {
    /// Opens the photo's file.
    public let load: @Sendable () async throws -> Data

    /// The edit for this photo alone, or nil to use the shared one.
    public var adjusted: EditRecipe?

    /// Creates a photo from the way to open it.
    public init(
        load: @escaping @Sendable () async throws -> Data, adjusted: EditRecipe? = nil
    ) {
        self.load = load
        self.adjusted = adjusted
    }
}
