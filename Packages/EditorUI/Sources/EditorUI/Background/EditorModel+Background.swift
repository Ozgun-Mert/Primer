import EditCore

/// The background tool's part of the editor: blurring or changing what lies behind the people.
extension EditorModel {
    /// A tap where the foreground mask is below this counts as a tap on the background.
    static let backgroundShare = 0.5

    /// Opens the background tool, or closes it.
    func toggleBackground() async {
        guard openTool != .background else {
            openTool = nil
            return
        }
        await openBackground()
    }

    /// Opens the background tool and finds out once whether anything stands in front.
    func openBackground() async {
        openTool = .background
        backgroundSession.foundNothing = await !renderer.hasForeground(photo)
    }

    /// True when a tap at this point of the photo hit the background.
    func isBackground(at position: Position) async -> Bool {
        guard let share = await renderer.foregroundShare(at: position, of: photo) else {
            return false
        }
        return share < Self.backgroundShare
    }

    /// The chosen background, or nil while it stays as it is.
    var backgroundChoice: BackgroundChoice? {
        shownRecipe.background.choice
    }

    /// Chooses what happens behind the people, or keeps the original background with nil.
    func choose(_ choice: BackgroundChoice?) {
        var recipe = history.current
        recipe.background.choice = choice
        change(to: recipe)
    }
}
