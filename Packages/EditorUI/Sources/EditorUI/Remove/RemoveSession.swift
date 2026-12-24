/// What the remove tool knows besides the recipe.
struct RemoveSession {
    /// True when the last circled area was too large to remove cleanly.
    var wasTooLarge = false
}
