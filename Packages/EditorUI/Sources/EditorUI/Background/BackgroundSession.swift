/// What the background tool knows besides the recipe.
struct BackgroundSession {
    /// True once Vision has looked and found no person and no main object to keep.
    var foundNothing = false

    /// True when the photo chosen for the background couldn't be opened.
    var couldNotOpenPhoto = false
}
