# Primer: how it works inside

[SPEC.md](SPEC.md) says what the app does. This file says how. The numbers marked "start value" are first guesses that get tuned with real photos in the milestone that builds the feature.

## 1. Building blocks

```
App (iPhone, iPad, Mac) ──┐
                          ├──> EditorUI ──> PhotoEngine ──> EditCore
PhotosExtension ──────────┘
```

Arrows point one way only. A part never knows about the parts to its left, and `scripts/check_rules.py` enforces that in CI.

| Part | Job | May import | Tested on |
|---|---|---|---|
| `Packages/EditCore` | Decisions and maths: the recipe, smart crop, makeup colours, object removal, undo | Foundation | Linux (free and fast) |
| `Packages/PhotoEngine` | Everything that touches a real photo: open, find people, draw, save | Vision, Core Image, Metal, ImageIO, Photos, EditCore | Mac, without a simulator |
| `Packages/EditorUI` | Screens and controls | SwiftUI, PhotosUI, PhotoEngine, EditCore | Mac, plus simulators through `AppUITests` |
| `App`, `PhotosExtension` | Thin shells that start EditorUI | SwiftUI, Photos, PhotosUI and the three packages | iPhone and iPad simulators |

As much as possible lives in EditCore, because it can be tested without a Mac.

## 2. The recipe

The app never changes a photo step by step. It keeps the original file and a small list of everything the user changed, and draws the finished picture from those two.

```swift
/// Everything the user changed. The original photo is never touched.
public struct EditRecipe: Codable, Equatable, Sendable {
    public var version = 1
    public var removedAreas: [RemovedArea] = []
    public var removedSpots: [RemovedSpot] = []
    public var faces: [FaceEdit] = []
    public var background = BackgroundEdit.original
    public var light = LightEdit()
    public var crop = CropEdit()
}
```

This one idea gives us most of the app:

| Feature | How the recipe provides it |
|---|---|
| Undo and redo | A list of earlier recipes |
| Before and after | Draw with an empty recipe |
| Continue an edit later | Save the recipe next to the original |
| Many photos at once | Use the same recipe on another photo |
| Apple Photos | Photos stores the recipe together with the photo |
| Full quality | Draw small for the screen, and full size from the original when saving |

All positions in a recipe are fractions from 0 to 1, measured from the top left corner, so they fit every size of the same photo.

## 3. Order of drawing

1. Repairs: removed objects and spots
2. Skin, teeth and eyes
3. Makeup
4. Background
5. Light, colour and filter, for the whole picture, so person and background match
6. Straighten, crop, fill missing background

## 4. Quality

**Opening.** The photo picker uses `preferredItemEncoding: .current`, so Apple hands over the file as it is instead of converting it. The original bytes are kept.

**Working.** Core Image calculates with 16-bit floating point numbers in extended linear Display P3. That is wider than any iPhone photo, so nothing gets rounded away between steps.

**Saving.**

- Nothing changed: copy the original file byte for byte.
- HEIC stays HEIC (10-bit if the original was 10-bit), JPEG stays JPEG, PNG stays PNG.
- Encode once, at the highest quality setting.
- Keep the colour profile, date, place, camera details and the HDR gain map.
- Write files with Core Image and ImageIO, and hand the finished file to Photos. Never go through `UIImage` or `NSImage`, which lose data.

**An honest limit:** an edited JPEG or HEIC has to be compressed again once. At the highest setting nobody can see the difference, but the file is not bit-identical. PNG is exact.

| Automated check | Passes when |
|---|---|
| Nothing changed | The saved file equals the original byte for byte |
| Resolution | Width and height match the original, or exactly match the crop |
| Colour | Same colour profile and bit depth |
| Photo details | Date, place and camera entries are equal |
| Compression | The PSNR, a measure of similarity, between drawn picture and saved file is at least 45 dB |
| Untouched areas | With only lipstick added, every pixel outside the lip mask is unchanged in the drawn picture |
| HDR | The saved file still has a gain map if the original had one |

## 5. Finding people

| We need | Apple request |
|---|---|
| Faces and their 76 points | `VNDetectFaceLandmarksRequest` |
| Bodies, for cropping | `DetectHumanRectanglesRequest` |
| A separate mask for each person | `GeneratePersonInstanceMaskRequest` |
| One mask when there are too many people to separate | `GeneratePersonSegmentationRequest` |
| The main object when there is no person | `GenerateForegroundInstanceMaskRequest` |
| Tilted horizon | `DetectHorizonRequest` |

- **Old or new face request?** Developers [report](https://developer.apple.com/forums/thread/810143) shifted points on iOS 26, and one of them found that the older `VNDetectFaceLandmarksRequest` still worked. We start with the older one and measure both in milestone 1.
- **Safety check.** If points lie clearly outside the face, the face counts as unreadable and makeup is not offered for it.
- **One format.** Results become a plain `PhotoFindings` value in EditCore. Vision measures from the bottom left corner, so exactly one function in PhotoEngine converts to top left.
- **Tests.** Some Vision requests don't run in the simulator. Tests of screens and drawing therefore use `RecordedFindings`: small JSON files with positions only, no photos. The type that finds people hides behind one protocol, `PeopleFinder`, so tests can swap it.

## 6. Smart crop

`CropPlanner` in EditCore is pure maths: photo size, findings and wanted shape go in, a crop rectangle comes out.

1. **Who counts?** The tapped person. Otherwise everyone whose face is at least 40% as tall as the tallest face, so passers-by in the background don't count.
2. **Where is the middle?** Halfway between the outer edges of the counted faces. Without a visible face, the middle of the bodies, then the main object, then the photo.
3. **Largest crop:** the biggest rectangle of the wanted shape that fits into the photo.
4. **Largest centred crop:** the biggest one that has the middle from step 2 at its centre.
5. **Choose the width.** If the centred crop is at least 75% as wide as the largest crop, use it. If not, the person stands too close to the edge: use 75% of the largest width, move it as close to the person as the photo allows, and offer Fill background.
6. **Choose the height.** Put the eyes 38% below the top edge. If the whole body fits, centre the body instead, so feet are not cut off.
7. **Keep faces whole.** Each face needs room for hair (60% of its height above) and chin (20% below). Move the crop, then enlarge it, until every counted face fits.
8. Round to whole pixels. Never scale.

The percentages are start values.

| Test case | Expected result |
|---|---|
| One person in the middle | Centred within 2% of the width, crop as large as possible |
| Person left of the middle | Centred, crop a little smaller |
| Person at the very edge | Still fully visible, Fill background offered on the correct side |
| Group of three | Middle of the group centred, no face cut |
| Small faces in the background | Ignored |
| No person at all | Main object, otherwise the middle of the photo |
| Face touching the top edge | Crop starts at the top edge |
| 10,000 random photos and shapes | Always inside the photo and always the right shape, to the pixel |

## 7. Makeup

**Where.** A smooth curve through Apple's points outlines each area, with a soft edge. The opening of the mouth is cut out, so teeth stay clean. Pixels whose colour is far from the rest of the area, such as hair, fingers or glasses, are skipped.

**Which colour.** Makeup shifts colours instead of covering them. In the OKLab colour space, which is close to how people see:

```
shift    = (shade − average colour of the area) × strength
newPixel = oldPixel + shift
```

Every pixel keeps its difference from the average, so texture, shine and shadows survive. Lightness is shifted only half as much as colour (start value), which protects the natural shading.

**Every skin tone.** The colour maths lives in EditCore and is tested with all shades on the ten colours of the Monk Skin Tone Scale:

`#f6ede4 #f3e7db #f7ead0 #eadaba #d7bd96 #a07e56 #825c43 #604134 #3a312a #292420`

At default strength, the change must be visible but subtle on every tone (OKLab distance between 0.03 and 0.12, start values) and must go towards the chosen shade. The scale may be used commercially with credit, so the test file names it: Ellis Monk, Monk Skin Tone Scale, skintone.google, CC BY 4.0.

The graphics code in PhotoEngine must give the same results as EditCore, and a test compares both.

## 8. Skin, teeth and eyes

- **Even skin:** split the skin into broad colour and fine detail, smooth only the broad colour, then put the detail back. At the maximum, at least 60% of the fine detail must remain (start value).
- **Spots:** copy clean skin from right next to the spot and blend the edge.
- **Dark circles:** move the colour under the eyes towards the colour of the cheek.
- **Teeth:** inside the mouth, pick only bright pixels with little colour, then reduce yellow and brighten slightly.
- **Eyes:** brighten slightly. Red eyes: inside a small circle around each pupil that Vision found, red pixels turn dark grey, and a blue, green or brown iris stays. This replaced Core Image's built-in correction in milestone 6, because that one looks for faces with its own older detector, which can disagree with Vision, and it can't be tested on Linux with the ten skin tones.

## 9. Background

- Vision's mask is coarser than the photo. `MaskEdges` in EditCore fits its edge to the photo, so single hairs look right. Near the coarse edge, each pixel is compared with the colours of the person and of the background close to it, and a pixel halfway between them counts as half person. A guided filter (He, Sun and Tang, 2010) then smooths the result along the photo's edges. A guided filter alone keeps the soft tail of Vision's edge where the background is plain, so it moved the edge by up to four pixels in the tests. Where person and background have almost the same colour, the coarse mask stays. Edges are fitted at most 3,072 pixels large, which keeps memory within an iPhone's means, and enlarged smoothly from there.
- **Patents, checked on 24 December 2026:** a search found no patent on the guided filter. The related Microsoft patent on interactive matting, [US 8,386,964](https://patents.google.com/patent/US8386964), is listed as expired. This is not legal advice, so check again before the app earns money.
- **Blur:** remove the person from the background and fill the gap before blurring. Otherwise a glowing outline appears. The gap is filled from blurs of the background alone, the smallest first. Along the edge, the person's colours come from the person nearby, so single hairs keep no seam of the old background.
- **Colour and Photo:** the person goes over a plain colour or another photo, which fills the picture and is cut to it. The other photo is kept next to the edit, like the original, so the edit can be continued later.
- **HDR:** the gain map's background changes with the photo's. A blurred background gets its extra brightness blurred too, and a replaced background gets none, so the old background's highlights don't shine through. Gain maps with 16-bit or floating point numbers keep their brightness as it was.
- Without a person, Vision's mask of the main object is used. ID photos keep their background, like their face.
- **Fill missing background:** mirror the edge of the photo outwards and blur it more the further out it goes. The original part of the photo is never changed. The mirrored copy is made of the background alone, with the person taken out as for Blur, because a person at the edge would otherwise appear a second time, mirrored. The HDR gain map is mirrored the same way. Moving the crop frame by hand keeps it inside the photo, so it ends Fill background.

## 10. Removing objects without AI

`PatchFill` in EditCore copies small pieces from elsewhere in the same photo into the gap. It starts where lines run into the gap, so edges continue naturally (Criminisi, Pérez and Toyama, 2004). It searches on a small copy of the photo to be fast, then copies the pieces at full size and blends the seams. The search runs on a copy whose longer side is at most 160 pixels, around the gap with as much room again on every side. At full size, each pixel of the gap takes the average of what the pieces of its small neighbours would put there, so neighbouring pieces fade into each other. Pixels outside the gap keep their exact values. A finger's line counts as a circle when it ends near where it started; otherwise everything near the line goes, so a thin thing can be brushed over. While the finger draws, a magnifier in the top corner away from it shows what lies under it. Anything larger than 5% of the photo is refused with a sentence that suggests cropping. Cancel takes back a removal that is still being worked out; the work already started finishes in the background and is thrown away.

**Patents, checked on 22 December 2026:** the patent for this method, [US 6,987,520](https://patents.google.com/patent/US6987520B2/en), is listed as expired. The faster PatchMatch method must **not** be used: [US 8,285,055](https://patents.google.com/patent/US8285055B1/en) is listed as active until 2031. This is not legal advice, so check again before the app earns money.

## 11. Many photos and Apple Photos

- **Many photos:** `BatchRecipe` in EditCore takes from one edit what suits other photos: Auto, the light, the filter, the crop shape, the background and a finished makeup look. Faces and crops are found again in every photo, and Auto measures every photo on its own. `BatchEditor` opens, draws and saves the photos one after the other, each with a renderer of its own, so memory stays level. Another photo as a background is left out for many photos, because it is kept next to a recent edit.
- **Apple Photos:** `PhotosExtension` is a photo editing extension for iPhone and iPad. Photos keeps the original, and Primer stores its recipe as the adjustment data, named by `PhotosAdjustment`, so Revert works and the edit can be continued. Photos shows its own Cancel and Done, so the editor shows only Undo and Redo at the top. Another photo as a background is left out here too.

## 12. Screens

- `EditorModel` holds the current recipe and the undo list. Views show its state and call its functions. They never touch pixels.
- The layout depends on the available width, never on the name of the device. Narrow means tools below the photo, wide means tools beside it. That covers iPhone, the foldable iPhone Duo, iPad split screen and Mac windows.
- `Renderer` is an actor. It draws in the background, so the screen never freezes, and drops outdated previews while a slider moves.

## 13. Privacy

- The only permission is "add photos", asked at the first save.
- On the Mac, the app runs in Apple's sandbox without network permission, so macOS itself blocks internet access. iOS has no such switch, so CI rejects network code instead.
- Originals and recipes of recent edits stay in the app's private folder.
- The privacy manifest states that no data is collected.

## 14. Tools that are not part of the app

| Tool | Job | Licence |
|---|---|---|
| [XcodeGen](https://github.com/yonaskolb/XcodeGen) | Creates the Xcode project from the text file `project.yml`, so nobody needs to open Xcode | MIT |
| [SwiftLint](https://github.com/realm/SwiftLint) | Limits length and complexity, forbids crash-prone shortcuts | MIT |
| swift-format | Uniform formatting. Comes with Swift | Apache 2.0 |

## 15. What could go wrong

| Risk | When we find out | Way out |
|---|---|---|
| Face points are shifted or too coarse for makeup | Milestone 1, on the owner's phone | Simpler makeup, or Google's face model (Apache 2.0) if the owner agrees |
| Vision doesn't run on GitHub's Macs | Milestone 1 | Tests use recorded findings, real detection is checked on the phone |
| Very large photos use too much memory, above all inside Apple Photos | Milestones 2 and 9 | Core Image draws in tiles, only one full-size picture in memory |
| Free Mac minutes run out | Any time while the repository is private | Make it public, or use Codemagic (see [BUILDING.md](BUILDING.md)) |
| App Store rules change | Already known: from April 2027 Apple requires the iOS 27 SDK | CI uses Xcode 27 from the start |
