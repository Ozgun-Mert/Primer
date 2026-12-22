extension CropPlanner {
    /// Step 8: whole pixels, the exact shape, and inside the photo. Nothing is scaled.
    func rounded(_ crop: PixelBox, shape: CropShape) -> PixelRect {
        var width = min(Int(crop.width.rounded()), photo.width)
        width = max(width, 1)
        while width > 1 && shape.height(forWidth: width) > photo.height {
            width -= 1
        }
        let height = max(min(shape.height(forWidth: width), photo.height), 1)
        let x = min(max(Int((crop.middleX - Double(width) / 2).rounded()), 0), photo.width - width)
        let y = min(max(Int(crop.minY.rounded()), 0), photo.height - height)
        return PixelRect(x: x, y: y, width: width, height: height)
    }
}
