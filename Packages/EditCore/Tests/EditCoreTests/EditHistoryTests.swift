import EditCore
import Testing

@Test func newHistoryHasNothingToUndoOrRedo() {
    let history = EditHistory()

    #expect(history.current == EditRecipe())
    #expect(!history.canUndo)
    #expect(!history.canRedo)
}

@Test func continuedEditStartsWithItsRecipeAndNothingToUndo() {
    let saved = recipe(brightness: 0.3)

    let history = EditHistory(startingWith: saved)

    #expect(history.current == saved)
    #expect(!history.canUndo)
    #expect(!history.canRedo)
}

@Test func undoGoesBackToTheRecipeFromBefore() {
    var history = EditHistory()
    history.record(recipe(brightness: 0.3))

    history.undo()

    #expect(history.current == EditRecipe())
    #expect(!history.canUndo)
    #expect(history.canRedo)
}

@Test func redoBringsBackTheUndoneChange() {
    var history = EditHistory()
    history.record(recipe(brightness: 0.3))
    history.undo()

    history.redo()

    #expect(history.current == recipe(brightness: 0.3))
    #expect(history.canUndo)
    #expect(!history.canRedo)
}

@Test func undoAndRedoWithNothingLeftChangeNothing() {
    var history = EditHistory()
    history.record(recipe(brightness: 0.3))
    let before = history

    history.redo()
    #expect(history == before)

    history.undo()
    let atTheStart = history
    history.undo()
    #expect(history == atTheStart)
}

@Test func newChangeAfterUndoCannotBeRedoneOver() {
    var history = EditHistory()
    history.record(recipe(brightness: 0.3))
    history.undo()

    history.record(recipe(brightness: -0.3))

    #expect(history.current == recipe(brightness: -0.3))
    #expect(!history.canRedo)
    history.undo()
    #expect(history.current == EditRecipe())
}

@Test func recordingTheCurrentRecipeAgainAddsNoUndoStep() {
    var history = EditHistory()
    history.record(recipe(brightness: 0.3))

    history.record(recipe(brightness: 0.3))
    history.undo()

    #expect(history.current == EditRecipe())
    #expect(!history.canUndo)
}

@Test func recordingTheCurrentRecipeAgainKeepsRedo() {
    var history = EditHistory()
    history.record(recipe(brightness: 0.3))
    history.undo()

    history.record(EditRecipe())

    #expect(history.canRedo)
}

@Test func manyChangesUndoAllTheWayBackInOrder() {
    let steps = 10_000
    var history = EditHistory()
    for step in 1...steps {
        history.record(recipe(brightness: Double(step)))
    }

    for step in stride(from: steps - 1, through: 0, by: -1) {
        history.undo()
        #expect(history.current.light.brightness == Double(step))
    }
    #expect(!history.canUndo)
}

@Test func randomStepsBehaveLikeOneListWithAPosition() {
    var generator = SeededGenerator(seed: 2026)
    var history = EditHistory()
    var expected = ListOfSteps()

    for _ in 0..<10_000 {
        let step = RandomStep.allCases.randomElement(using: &generator) ?? .undo
        let newRecipe = randomRecipe(using: &generator)
        history.apply(step, recipe: newRecipe)
        expected.apply(step, recipe: newRecipe)

        guard history.current == expected.current else {
            Issue.record("After \(step), the current recipe is wrong.")
            return
        }
        #expect(history.canUndo == expected.canUndo)
        #expect(history.canRedo == expected.canRedo)
    }
}

private func recipe(brightness: Double) -> EditRecipe {
    var recipe = EditRecipe()
    recipe.light.brightness = brightness
    return recipe
}

private enum RandomStep: CaseIterable {
    case change
    case undo
    case redo
}

extension EditHistory {
    fileprivate mutating func apply(_ step: RandomStep, recipe: EditRecipe) {
        switch step {
        case .change:
            record(recipe)
        case .undo:
            undo()
        case .redo:
            redo()
        }
    }
}

/// The simplest undo that is clearly right: every recipe in one list, and a position in it.
private struct ListOfSteps {
    private var recipes = [EditRecipe()]
    private var position = 0

    var current: EditRecipe { recipes[position] }
    var canUndo: Bool { position > 0 }
    var canRedo: Bool { position < recipes.count - 1 }

    mutating func apply(_ step: RandomStep, recipe: EditRecipe) {
        switch step {
        case .change:
            guard recipe != current else { return }
            recipes.removeSubrange((position + 1)...)
            recipes.append(recipe)
            position += 1
        case .undo:
            position = max(position - 1, 0)
        case .redo:
            position = min(position + 1, recipes.count - 1)
        }
    }
}
