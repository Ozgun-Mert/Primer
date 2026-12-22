/// Everything the user changed. The original photo is never touched.
///
/// Each tool adds its own part to the recipe in the milestone that builds the tool,
/// so the recipe only holds what the app can already do.
public struct EditRecipe: Codable, Equatable, Sendable {
    /// The format of a saved recipe, so a later app can still read an edit saved today.
    public var version = 1

    /// The light sliders, which act on the whole picture.
    public var light = LightEdit()

    /// The crop, which is drawn last.
    public var crop = CropEdit()

    /// False for ID photos, because many authorities reject retouched photos. The face tools
    /// check it before they change skin, teeth, eyes or makeup.
    public var allowsRetouching: Bool {
        guard case .idPhoto = crop.choice else { return true }
        return false
    }

    /// The exact size the saved photo must have, or nil to keep the cropped pixels as they are.
    public var exactSize: PixelSize? {
        guard case .idPhoto(let document) = crop.choice else { return nil }
        return document.pixelSize
    }

    /// Creates a recipe that changes nothing.
    public init() {}

    /// Reads a saved recipe. A part that an older app didn't save yet starts unchanged.
    public init(from decoder: any Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        version = try saved.decodeIfPresent(Int.self, forKey: .version) ?? 1
        light = try saved.decodeIfPresent(LightEdit.self, forKey: .light) ?? LightEdit()
        crop = try saved.decodeIfPresent(CropEdit.self, forKey: .crop) ?? CropEdit()
    }
}
