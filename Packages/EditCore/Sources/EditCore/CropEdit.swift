/// The crop: which shape the user chose and which part of the photo it keeps.
public struct CropEdit: Codable, Equatable, Sendable {
    /// The shape the user chose, or nil while the photo isn't cropped.
    public var choice: CropChoice?

    /// The part of the upright photo to keep, or nil for the whole photo.
    public var area: Area?

    /// Creates a crop that keeps the whole photo.
    public init() {}

    /// Creates a crop that keeps one part of the photo in the chosen shape.
    public init(choice: CropChoice, area: Area) {
        self.choice = choice
        self.area = area
    }
}
