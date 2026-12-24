/// The crop: which shape the user chose and which part of the photo it keeps.
public struct CropEdit: Codable, Equatable, Sendable {
    /// The shape the user chose, or nil while the photo isn't cropped.
    public var choice: CropChoice?

    /// The part of the upright photo to keep, or nil for the whole photo. With Fill
    /// background, it may reach past the left or right edge.
    public var area: Area?

    /// True when a soft copy of the background fills the part of the crop that lies outside
    /// the photo, so a person at the edge can stand in the middle.
    public var fillsBackground = false

    /// Creates a crop that keeps the whole photo.
    public init() {}

    /// Creates a crop that keeps one part of the photo in the chosen shape, with the
    /// background filled in where the part reaches past the photo.
    public init(choice: CropChoice, area: Area, fillsBackground: Bool = false) {
        self.choice = choice
        self.area = area
        self.fillsBackground = fillsBackground
    }

    /// Reads a saved crop. Crops saved before Fill background existed don't fill.
    public init(from decoder: any Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        choice = try saved.decodeIfPresent(CropChoice.self, forKey: .choice)
        area = try saved.decodeIfPresent(Area.self, forKey: .area)
        fillsBackground = try saved.decodeIfPresent(Bool.self, forKey: .fillsBackground) ?? false
    }
}
