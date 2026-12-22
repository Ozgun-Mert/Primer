extension CropShape {
    /// Step 8 of smart crop: the rectangle of exactly this shape, in whole pixels and inside the
    /// photo, that comes closest to the given width, middle and top edge. Nothing is scaled.
    ///
    /// Moving and zooming by hand uses it too, so every crop has the shape the user chose.
    public func rect(width: Double, middleX: Double, top: Double, on photo: PixelSize) -> PixelRect
    {
        var pixels = max(min(Int(width.rounded()), photo.width), 1)
        while pixels > 1 && height(forWidth: pixels) > photo.height {
            pixels -= 1
        }
        let rows = max(min(height(forWidth: pixels), photo.height), 1)
        let x = min(max(Int((middleX - Double(pixels) / 2).rounded()), 0), photo.width - pixels)
        let y = min(max(Int(top.rounded()), 0), photo.height - rows)
        return PixelRect(x: x, y: y, width: pixels, height: rows)
    }
}
