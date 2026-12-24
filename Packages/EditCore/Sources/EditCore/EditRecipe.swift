/// Everything the user changed. The original photo is never touched.
///
/// Each tool adds its own part to the recipe in the milestone that builds the tool,
/// so the recipe only holds what the app can already do.
public struct EditRecipe: Codable, Equatable, Sendable {
    /// The format of a saved recipe, so a later app can still read an edit saved today.
    public var version = 1

    /// Auto's correction of light, colour and a tilted horizon, or nil while Auto is off.
    public var auto: AutoEdit?

    /// The light sliders, which act on the whole picture.
    public var light = LightEdit()

    /// The filter, or nil for none.
    public var filter: FilterEdit?

    /// The crop, which is drawn last.
    public var crop = CropEdit()

    /// Things the user circled to remove, drawn first of all, in the order they were circled.
    public var removals: [RemovedArea] = []

    /// Removed spots and skin, teeth and eye retouching, drawn after the removals.
    public var retouch = RetouchEdit()

    /// Makeup on the faces, drawn before light and filters, so the whole picture matches.
    public var makeup = MakeupEdit()

    /// What happens behind the people, drawn after makeup and before light and filters.
    public var background = BackgroundEdit()

    /// False for ID photos, because many authorities reject retouched photos. The face and
    /// background tools check it before they change skin, teeth, eyes, makeup or background.
    public var allowsRetouching: Bool {
        guard case .idPhoto = crop.choice else { return true }
        return false
    }

    /// The exact size the saved photo must have, or nil to keep the cropped pixels as they are.
    public var exactSize: PixelSize? {
        guard case .idPhoto(let document) = crop.choice else { return nil }
        return document.pixelSize
    }

    /// True when drawing the recipe gives back the original exactly: nothing is on, every
    /// slider is in the middle and a filter, if chosen, has no strength. The original file is
    /// then saved byte for byte.
    public var changesNothing: Bool {
        auto == nil && light.isUnchanged && !(filter?.isVisible ?? false) && crop.area == nil
            && !makeup.isVisible && !retouch.isVisible && !background.isVisible
            && removals.isEmpty
    }

    /// Auto's light and the user's sliders together, which is what gets drawn.
    public var combinedLight: LightEdit {
        (auto?.light ?? LightEdit()).adding(light)
    }

    /// The turn that levels the horizon, in radians, or 0.
    public var turn: Double {
        auto?.turn ?? 0
    }

    /// Creates a recipe that changes nothing.
    public init() {}

    /// Reads a saved recipe. A part that an older app didn't save yet starts unchanged.
    public init(from decoder: any Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        version = try saved.decodeIfPresent(Int.self, forKey: .version) ?? 1
        auto = try saved.decodeIfPresent(AutoEdit.self, forKey: .auto)
        light = try saved.decodeIfPresent(LightEdit.self, forKey: .light) ?? LightEdit()
        filter = try saved.decodeIfPresent(FilterEdit.self, forKey: .filter)
        crop = try saved.decodeIfPresent(CropEdit.self, forKey: .crop) ?? CropEdit()
        makeup = try saved.decodeIfPresent(MakeupEdit.self, forKey: .makeup) ?? MakeupEdit()
        removals = try saved.decodeIfPresent([RemovedArea].self, forKey: .removals) ?? []
        retouch = try saved.decodeIfPresent(RetouchEdit.self, forKey: .retouch) ?? RetouchEdit()
        background =
            try saved.decodeIfPresent(BackgroundEdit.self, forKey: .background) ?? BackgroundEdit()
    }
}
