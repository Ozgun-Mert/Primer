/// The part of one edit that goes to many photos: Auto, the light, the filter, the crop shape,
/// the background and a finished makeup look.
///
/// Faces and crops are found again in every photo. Spots, removed objects and shades chosen
/// one by one stay with the photo they were made on, because they are somewhere else in
/// every other photo.
public struct BatchRecipe: Codable, Equatable, Sendable {
    /// True when Auto was on. Auto measures every photo on its own.
    public var usesAuto = false

    /// The light sliders.
    public var light = LightEdit()

    /// The filter, or nil for none.
    public var filter: FilterEdit?

    /// The crop shape, or nil to keep every photo whole.
    public var cropChoice: CropChoice?

    /// The background.
    public var background = BackgroundEdit()

    /// The finished look of the first face with one, put on every face.
    public var look: MakeupLookChoice?

    /// Takes what can be passed on from one photo's recipe.
    public init(from recipe: EditRecipe) {
        usesAuto = recipe.auto != nil
        light = recipe.light
        filter = recipe.filter
        cropChoice = recipe.crop.choice
        background = recipe.background
        look = recipe.makeup.faces.lazy.compactMap(\.look).first
    }

    /// The recipe for one photo, from what Vision found in it, its upright size, and, when
    /// Auto is used, Auto's measurement of that photo.
    public func recipe(for findings: PhotoFindings, photo: PixelSize, auto: AutoEdit?)
        -> EditRecipe
    {
        var recipe = EditRecipe()
        recipe.auto = usesAuto ? auto : nil
        recipe.light = light
        recipe.filter = filter
        recipe.background = background
        if let choice = cropChoice {
            recipe.crop = crop(to: choice, findings: findings, photo: photo)
        }
        if let look = look?.look, recipe.allowsRetouching {
            for face in findings.faces {
                var makeup = FaceMakeup(face: face)
                makeup.apply(look, strength: self.look?.strength ?? MakeupLook.startStrength)
                recipe.makeup[face] = makeup
            }
        }
        return recipe
    }

    /// The crop of the chosen shape with the people of this photo in the middle.
    private func crop(to choice: CropChoice, findings: PhotoFindings, photo: PixelSize)
        -> CropEdit
    {
        guard choice != .original else { return CropEdit() }
        if case .idPhoto(let document) = choice,
            let face = findings.faces.max(by: { $0.box.height < $1.box.height })
        {
            let plan = IDPhotoPlanner(photo: photo).plan(for: document, face: face)
            return CropEdit(choice: choice, area: plan.rect.area(on: photo))
        }
        let plan = CropPlanner(photo: photo, findings: findings).plan(for: choice.shape(for: photo))
        return CropEdit(choice: choice, area: plan.rect.area(on: photo))
    }
}
