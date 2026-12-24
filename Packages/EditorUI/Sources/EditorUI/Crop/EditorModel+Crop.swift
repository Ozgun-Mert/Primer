import CoreGraphics
import EditCore
import Foundation
import PhotoEngine

/// The crop tool's part of the editor: choosing a shape, centring a person, and moving and
/// zooming the photo inside the frame.
extension EditorModel {
    /// A crop frame never gets smaller than this share of the photo's shorter side, so the
    /// photo can't be zoomed into single pixels.
    static let smallestCropShare = 0.1

    /// Opens or closes the crop tool. Opening it looks for people once.
    func toggleCropping() async {
        openTool = isCropping ? nil : .crop
        guard isCropping else { return }
        var whole = history.current
        whole.crop = CropEdit()
        cropSession.wholePicture = await renderer.preview(
            of: photo, with: whole, longestSide: Self.previewSide)
        startLookingForPeople()
        cropSession.faceMiddles = await findings.faces.map {
            Position(x: $0.box.x + $0.box.width / 2, y: $0.box.y + $0.box.height / 2)
        }
    }

    /// What Vision found, once it has looked.
    var findings: PhotoFindings {
        get async {
            startLookingForPeople()
            return await cropSession.search?.value ?? PhotoFindings()
        }
    }

    /// Starts Vision looking for people and faces, once for the photo. Crop and makeup both
    /// use what it finds.
    func startLookingForPeople() {
        guard cropSession.search == nil else { return }
        #if DEBUG
            if let recorded = TestLaunch.findings() {
                cropSession.search = Task { recorded }
                return
            }
        #endif
        let photo = photo
        cropSession.search = Task {
            // This request is the older one of the two that milestone 1 compares on the
            // owner's phone. Without findings, the crop keeps the middle of the photo.
            let finder = VisionPeopleFinder(faceRequest: .older)
            return (try? await finder.findings(in: photo.originalData)) ?? PhotoFindings()
        }
    }

    /// The shape the photo is cropped to now, or nil while it is uncropped.
    var cropChoice: CropChoice? {
        history.current.crop.choice
    }

    /// Crops to a shape with the people in the middle. With `tapped`, that person alone.
    func crop(to choice: CropChoice, tapped: Position? = nil) async {
        cropSession.idPhotoProblem = nil
        cropSession.filledArea = nil
        if case .idPhoto(let document) = choice,
            await cropIDPhoto(document, tapped: tapped)
        {
            return
        }
        guard choice != .original else {
            var recipe = history.current
            recipe.crop = CropEdit()
            change(to: recipe)
            return
        }
        let planner = CropPlanner(photo: photoSize, findings: await findings)
        let plan = planner.plan(for: choice.shape(for: photoSize), tapped: tapped)
        cropSession.filledArea = plan.filledRect?.area(on: photoSize)
        var recipe = history.current
        recipe.crop = CropEdit(choice: choice, area: plan.rect.area(on: photoSize))
        change(to: recipe)
    }

    /// Puts the person in the middle and fills the part of the crop beyond the photo's edge
    /// with a soft copy of the background, as one step for Undo.
    func fillBackground() {
        guard let choice = cropChoice, let area = cropSession.filledArea else { return }
        var recipe = history.current
        recipe.crop = CropEdit(choice: choice, area: area, fillsBackground: true)
        change(to: recipe)
    }

    /// True when Fill background can put the person in the middle of the current crop.
    var canFillBackground: Bool {
        cropSession.filledArea != nil && !history.current.crop.fillsBackground
    }

    /// Places the head the way the document asks. Returns false without a face, after noting
    /// the problem, so the photo is cropped to the shape in the middle instead.
    private func cropIDPhoto(_ document: IDDocument, tapped: Position?) async -> Bool {
        let faces = await findings.faces
        let tappedFace = tapped.flatMap { point in
            faces.first {
                point.x >= $0.box.x && point.x <= $0.box.x + $0.box.width
                    && point.y >= $0.box.y && point.y <= $0.box.y + $0.box.height
            }
        }
        guard let face = tappedFace ?? faces.max(by: { $0.box.height < $1.box.height }) else {
            cropSession.idPhotoProblem = .noFace
            return false
        }
        let plan = IDPhotoPlanner(photo: photoSize).plan(for: document, face: face)
        cropSession.idPhotoProblem = plan.isTooClose ? .tooClose : nil
        var recipe = history.current
        recipe.crop = CropEdit(choice: .idPhoto(document), area: plan.rect.area(on: photoSize))
        change(to: recipe)
        return true
    }

    /// Puts the tapped person in the middle of the chosen shape.
    func centre(on tapped: Position) async {
        guard let choice = cropChoice else { return }
        await crop(to: choice, tapped: tapped)
    }

    /// The crop area after moving the photo inside the frame by fractions of the photo, and
    /// zooming it, where a zoom above 1 makes the frame cover less of the photo.
    /// Moving the frame keeps it inside the photo, so it ends Fill background.
    func movedCrop(by offset: CGSize, zoom: Double) -> Area? {
        guard let area = history.current.crop.area else { return nil }
        guard offset != .zero || zoom != 1 else { return area }
        let smallest = Self.smallestCropShare * min(1, area.height / area.width)
        let width = min(max(area.width / zoom, smallest), 1, area.width / area.height)
        let height = width * area.height / area.width
        let middleX = area.x + area.width / 2 - offset.width
        let middleY = area.y + area.height / 2 - offset.height
        let x = min(max(middleX - width / 2, 0), 1 - width)
        let y = min(max(middleY - height / 2, 0), 1 - height)
        return Area(x: x, y: y, width: width, height: height)
    }

    /// Keeps the frame where the user moved and zoomed it, as one step for Undo.
    func moveCrop(by offset: CGSize, zoom: Double) {
        guard let choice = cropChoice, let area = movedCrop(by: offset, zoom: zoom) else { return }
        let shape = choice.shape(for: photoSize)
        var recipe = history.current
        recipe.crop = CropEdit(choice: choice, area: exact(area, shape: shape))
        change(to: recipe)
    }

    /// The area in whole pixels and the exact shape, as smart crop gives it.
    private func exact(_ area: Area, shape: CropShape) -> Area {
        let width = area.width * Double(photoSize.width)
        let middleX = (area.x + area.width / 2) * Double(photoSize.width)
        let top = area.y * Double(photoSize.height)
        return shape.rect(width: width, middleX: middleX, top: top, on: photoSize)
            .area(on: photoSize)
    }
}
