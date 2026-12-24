import EditCore
import Foundation
import Testing

@Test func newStoreHasNoEdits() {
    let store = RecentEditsStore(folder: emptyFolder())

    #expect(store.all().isEmpty)
}

@Test func addedEditCanBeContinuedWithItsOriginalAndRecipe() throws {
    let store = RecentEditsStore(folder: emptyFolder())
    let original = Data((0..<1_000).map { UInt8($0 % 251) })

    var edit = try store.add(original: original, format: .heic, at: moment(1))
    edit.recipe.light.warmth = 0.4
    try store.save(edit)

    let continued = try #require(store.all().first)
    #expect(continued == edit)
    #expect(continued.recipe.light.warmth == 0.4)
    #expect(try store.original(of: continued) == original)
}

@Test func newestEditComesFirst() throws {
    let store = RecentEditsStore(folder: emptyFolder())
    let older = try store.add(original: Data([1]), format: .jpeg, at: moment(10))
    let newer = try store.add(original: Data([2]), format: .png, at: moment(20))

    #expect(store.all().map(\.id) == [newer.id, older.id])

    var changed = older
    changed.changed = moment(30)
    try store.save(changed)
    #expect(store.all().map(\.id) == [older.id, newer.id])
}

@Test func deletedEditIsGoneWithItsOriginal() throws {
    let store = RecentEditsStore(folder: emptyFolder())
    let kept = try store.add(original: Data([1]), format: .jpeg, at: moment(1))
    let deleted = try store.add(original: Data([2]), format: .jpeg, at: moment(2))

    try store.delete(deleted)

    #expect(store.all() == [kept])
    #expect(throws: (any Error).self) { try store.original(of: deleted) }
    #expect(try store.original(of: kept) == Data([1]))
}

@Test func backgroundPhotoIsKeptWithTheEdit() throws {
    let store = RecentEditsStore(folder: emptyFolder())
    var edit = try store.add(original: Data([1]), format: .jpeg, at: moment(1))
    let photo = Data((0..<500).map { UInt8($0 % 7) })

    let name = try store.addBackground(photo, to: edit)
    edit.recipe.background = BackgroundEdit(choice: .photo(name))
    try store.save(edit)

    let continued = try #require(store.all().first)
    #expect(continued.recipe.background.choice == .photo(name))
    #expect(try store.background(name, of: continued) == photo)
    try store.delete(continued)
    #expect(throws: (any Error).self) { try store.background(name, of: continued) }
}

@Test func brokenEditIsLeftOutAndHidesNoOther() throws {
    let folder = emptyFolder()
    let store = RecentEditsStore(folder: folder)
    let good = try store.add(original: Data([1]), format: .png, at: moment(1))
    let broken = folder.appendingPathComponent("broken")
    try FileManager.default.createDirectory(at: broken, withIntermediateDirectories: true)
    try Data("not an edit".utf8).write(to: broken.appendingPathComponent("edit.json"))

    #expect(store.all() == [good])
}

/// A fixed time, so the order of edits doesn't depend on how fast the test runs.
private func moment(_ seconds: Double) -> Date {
    Date(timeIntervalSince1970: seconds)
}

/// A new folder that no other test uses.
private func emptyFolder() -> URL {
    FileManager.default.temporaryDirectory
        .appendingPathComponent("RecentEditsStoreTests")
        .appendingPathComponent(UUID().uuidString)
}
