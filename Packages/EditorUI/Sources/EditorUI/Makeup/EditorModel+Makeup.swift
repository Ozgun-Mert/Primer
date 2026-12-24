import EditCore

/// The makeup tool's part of the editor: choosing a face and a part, and putting shades on.
extension EditorModel {
    /// Opens the makeup tool on the biggest face, or closes it.
    func toggleMakeup() async {
        guard openTool != .face else {
            openTool = nil
            return
        }
        openTool = .face
        let faces = await findings.faces
        makeupSession.faceCount = faces.count
        makeupSession.foundNoFace = faces.isEmpty
        if faces.isEmpty { makeupSession.section = .spots }
        if let chosen = makeupSession.face, faces.contains(chosen) { return }
        makeupSession.face = faces.max { $0.box.width < $1.box.width }
    }

    /// Opens the tools for the part of the face under a tap on the photo, if it hit a face, or
    /// the background tool if it hit the background.
    func tapped(at position: Position) async {
        let faces = await findings.faces
        if openTool == .face && makeupSession.section == .spots {
            removeSpot(at: position, faces: faces)
            return
        }
        guard let tap = MakeupTap.at(position, faces: faces, photo: photoSize) else {
            if await isBackground(at: position) { await openBackground() }
            return
        }
        makeupSession.face = tap.face
        makeupSession.faceCount = faces.count
        makeupSession.foundNoFace = false
        if tap.onTeeth {
            makeupSession.section = .teeth
        } else if let part = tap.part {
            makeupSession.section = .part(part)
        }
        openTool = .face
    }

    /// Covers the tapped spot with clean skin from next to it, as one step for Undo.
    private func removeSpot(at position: Position, faces: [FaceFindings]) {
        var recipe = history.current
        recipe.retouch.spots.append(SpotFix.tapped(at: position, faces: faces, photo: photoSize))
        change(to: recipe)
    }

    /// Puts a shade on the chosen face, or takes the part's shade off with nil.
    func choose(_ shade: MakeupShade?, for part: MakeupPart) {
        guard let face = makeupSession.face else { return }
        var recipe = history.current
        recipe.makeup[face][part] = shade.map { MakeupChoice(shadeID: $0.id) }
        change(to: recipe)
    }

    /// Puts a finished look on the chosen face, or takes all its makeup off with nil.
    func choose(_ look: MakeupLook?) {
        guard let face = makeupSession.face else { return }
        var recipe = history.current
        var makeup = recipe.makeup[face]
        makeup.apply(look)
        recipe.makeup[face] = makeup
        change(to: recipe)
    }

    /// The finished look on the chosen face, or nil.
    var chosenLook: MakeupLook? {
        guard let face = makeupSession.face else { return nil }
        return shownRecipe.makeup[face].look?.look
    }

    /// The shade on a part of the chosen face, or nil.
    func chosenShade(for part: MakeupPart) -> MakeupShade? {
        guard let face = makeupSession.face else { return nil }
        return shownRecipe.makeup[face][part]?.shade
    }

    /// Why the chosen part can't get makeup, or nil when it can.
    func makeupProblem(for part: MakeupPart) -> MakeupProblem? {
        guard let face = makeupSession.face else { return nil }
        guard
            case .failure(let problem) = MakeupAreas(face: face, photo: photoSize).outlines(
                for: part)
        else { return nil }
        return problem
    }
}
