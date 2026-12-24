import EditCore

/// The remove tool's part of the editor: circling or brushing over something so it
/// disappears.
extension EditorModel {
    /// Opens the remove tool, or closes it.
    func toggleRemoving() {
        removeSession = RemoveSession()
        toggle(.remove)
    }

    /// Removes what the finger circled or brushed over, as one step for Undo. An area that is
    /// too large is left as it is, and the tool says so.
    func remove(along path: [Position]) {
        let area = RemovedArea(path: path.map(photoPosition(ofShown:)))
        guard area.isRemovable(on: photoSize) else {
            removeSession.wasTooLarge = true
            return
        }
        removeSession.wasTooLarge = false
        var recipe = history.current
        recipe.removals.append(area)
        change(to: recipe)
    }

    /// True while a removal is still being worked out.
    var isRemoving: Bool {
        openTool == .remove && isDrawingPreview && !history.current.removals.isEmpty
    }

    /// Takes back the removal that is still being worked out.
    func cancelRemoving() {
        guard isRemoving else { return }
        undo()
    }

    /// How large the finger's line is on the screen, for a photo shown `pointsPerPixel`
    /// points to one of its own pixels.
    func brushRadius(pointsPerPixel: Double) -> Double {
        RemovedArea.brushShare * Double(max(photoSize.width, photoSize.height)) * pointsPerPixel
    }
}
