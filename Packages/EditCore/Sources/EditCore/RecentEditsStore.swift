import Foundation

/// Keeps recent edits in a folder on the device: for each, the original photo and its recipe.
///
/// The folder is the app's private one, so originals and recipes never leave the device.
/// Each edit has a folder of its own with two files, `original` and `edit.json`, and one file
/// for each photo that was used as a background.
public struct RecentEditsStore: Sendable {
    /// The folder that holds one folder per edit.
    public let folder: URL

    /// Creates a store in `folder`. The folder is made when the first edit is added.
    public init(folder: URL) {
        self.folder = folder
    }

    /// Keeps a copy of the original photo and starts a new edit for it.
    public func add(original: Data, format: PhotoFormat, at time: Date) throws -> RecentEdit {
        let edit = RecentEdit(format: format, recipe: EditRecipe(), changed: time)
        try FileManager.default.createDirectory(
            at: place(of: edit), withIntermediateDirectories: true)
        try original.write(to: originalFile(of: edit), options: .atomic)
        try save(edit)
        return edit
    }

    /// Writes the edit's recipe and time, so the edit can be continued later.
    public func save(_ edit: RecentEdit) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        try encoder.encode(edit).write(to: recipeFile(of: edit), options: .atomic)
    }

    /// Every edit, the most recently changed first. An edit whose files can't be read is left
    /// out, so one broken edit never hides the others.
    public func all() -> [RecentEdit] {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        let edits = names.compactMap { name -> RecentEdit? in
            let file = folder.appendingPathComponent(name).appendingPathComponent("edit.json")
            guard let data = try? Data(contentsOf: file) else { return nil }
            return try? JSONDecoder().decode(RecentEdit.self, from: data)
        }
        return edits.sorted { $0.changed > $1.changed }
    }

    /// The original photo of an edit, byte for byte as it was opened.
    public func original(of edit: RecentEdit) throws -> Data {
        try Data(contentsOf: originalFile(of: edit))
    }

    /// Keeps a copy of a photo for the edit's background, and gives the name it is kept under.
    public func addBackground(_ photo: Data, to edit: RecentEdit) throws -> UUID {
        let name = UUID()
        try photo.write(to: backgroundFile(name, of: edit), options: .atomic)
        return name
    }

    /// A photo that the edit uses as its background.
    public func background(_ name: UUID, of edit: RecentEdit) throws -> Data {
        try Data(contentsOf: backgroundFile(name, of: edit))
    }

    /// Deletes the edit and its copy of the original. The photo in Photos is not touched.
    public func delete(_ edit: RecentEdit) throws {
        try FileManager.default.removeItem(at: place(of: edit))
    }

    private func place(of edit: RecentEdit) -> URL {
        folder.appendingPathComponent(edit.id.uuidString)
    }

    private func originalFile(of edit: RecentEdit) -> URL {
        place(of: edit).appendingPathComponent("original." + edit.format.fileExtension)
    }

    private func backgroundFile(_ name: UUID, of edit: RecentEdit) -> URL {
        place(of: edit).appendingPathComponent("background-" + name.uuidString)
    }

    private func recipeFile(of edit: RecentEdit) -> URL {
        place(of: edit).appendingPathComponent("edit.json")
    }
}
