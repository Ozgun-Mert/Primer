---
paths:
  - "Packages/PhotoEngine/**"
  - "Packages/EditCore/**"
---

# Photo quality

- Never change the original file. Always draw from the original plus the recipe.
- Never send a photo through `UIImage`, `NSImage`, `jpegData` or `UIGraphicsImageRenderer`. They silently lose resolution, colours or HDR.
- Load with `preferredItemEncoding: .current`, so Apple hands over the original file.
- Calculate in 16-bit float and extended linear Display P3. Convert once, when saving.
- The preview may be small. The saved photo is always drawn from the full-size original.
- Encode once, in the original's format, at the highest quality setting. Keep the colour profile, bit depth, HDR gain map, date, place and camera details.
- If nothing changed, copy the original bytes.
- Never resize, except for ID photos.
- Keep at most one full-size picture in memory. A 48-megapixel photo must open and save without crashing.
- An edit in one area leaves every pixel outside that area unchanged. Add each new tool to that test.
- Positions are fractions from 0 to 1, measured from the top left corner. Only one function converts from Vision's bottom-left positions.
