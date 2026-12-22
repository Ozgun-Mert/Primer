---
paths:
  - "**/*.swift"
---

# Swift code: understandable from day one

**Structure**

- One file has one job, and its name says which: `CropPlanner`, not `CropManager`, `Helpers` or `Utils`.
- Data flows one way. A view calls `EditorModel`, which changes the `EditRecipe`, which `Renderer` draws. Views never touch pixels, and the engine knows nothing about views.
- Use structs and plain functions. Use a class only for something that lives on and changes, such as `EditorModel`. No singletons and no global variables.
- Don't build for later. No unused options, and no protocol with a single implementation. `PeopleFinder` is the exception, because tests swap it.
- When the same logic appears a third time, move it into one function.

**Inside a function**

- Leave early with `guard` instead of nesting deeper.
- Give numbers a name and a reason: `let minimumCentredShare = 0.75  // below this, too much of the photo is lost`.
- Comments explain why, not what. Every public type has one `///` sentence. No commented-out code.

**Safety**

- No `!`, `try!`, `as!` or `fatalError`. Handle the error and show the user one sentence about what they can do.
- Use the Swift 6 language mode. Screens run on the main actor, photo work runs in the `Renderer` actor. No `@unchecked Sendable` and no `nonisolated(unsafe)`.

**Text**

- Everything the user reads goes through the String Catalog.

The limits for length and complexity are in `.swiftlint.yml`.
