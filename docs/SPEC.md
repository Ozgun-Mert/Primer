# Primer: what we are building

Agreed with the owner on 22 December 2026. This file says **what** the app does. [ARCHITECTURE.md](ARCHITECTURE.md) explains how it works inside, and [PLAN.md](PLAN.md) lists the steps to build it.

## The idea

Primer is a photo editor for people who have never edited a photo. They tap the part they want to change, such as the lips, the skin or the background, and see only the tools for that part. Everything runs on the device, costs nothing and keeps the full quality of the photo.

## Decisions

| Topic | Decision |
|---|---|
| Price | Free for users. No running costs for the owner. |
| Devices | iPhone, iPad and Mac from one codebase. No Android. |
| Oldest supported system | iOS, iPadOS and macOS 26. On iPhone that means iPhone 11 and newer, the range the owner tests on. |
| Language | English. All text sits in one String Catalog, so languages can be added later without changing code. |
| Technology | Swift and SwiftUI. Only Apple's own frameworks go into the app. |
| Editing style | Tap the photo. Six labelled buttons stay at the bottom for people who don't think of tapping. |
| Removing objects | Works without an AI model. |
| Publishing | For now, free installation on the owner's own devices. App Store later, once the owner decides to pay Apple's $99 a year. |
| Repository | Public while we build, if the owner wants free Mac builds, and private again afterwards. Only the owner switches it. |

## Fixed rules

Only the owner can change these.

| # | Rule | How we check it |
|---|---|---|
| 1 | **Full quality.** A saved photo keeps the resolution, colours, HDR and photo details of the original. Cropping cuts edges off but never shrinks or enlarges the rest. ID photos are the only exception, because authorities ask for an exact size. | Automated tests compare saved files with the originals. |
| 2 | **Offline.** The app never uses the internet. | CI rejects network code. |
| 3 | **Free.** No ads, purchases, accounts or watermarks. | Pull request review. |
| 4 | **Safe for commercial use.** Only our own code and Apple's frameworks. No outside packages and no AI model files. | CI rejects both. |
| 5 | **Three taps.** Once a photo is open, every common edit takes three taps or fewer. | An automated test counts the taps for every task in the table below. |
| 6 | **Every skin tone.** Makeup and skin tools look natural from very light to very dark skin. | Every shade is tested on ten skin tones, and the owner reviews real photos. |
| 7 | **Usable by everyone.** VoiceOver, the largest text sizes and strong contrast work on every screen. | Apple's accessibility audit runs on every screen in CI. |

### Taps for the common tasks

| Task | Taps |
|---|---|
| Fix light, colour and tilt | Auto (1) |
| Put me in the middle for a story | Crop, Story (2) |
| Put on lipstick | the lips, a shade (2) |
| Use a finished makeup look | Face, a look (2) |
| Remove a pimple | Face, Spots, the pimple (3) |
| Whiten teeth | the mouth, Whiten teeth (2) |
| Blur the background | the background, Blur (2) |
| Use another photo as background | the background, Photo, the photo (3) |
| Remove an object | Remove, circle it (2) |
| Save | Save (1) |

## Features

### 1. Open a photo

- The first screen has one large button, "Choose a photo". Recent edits are listed below it.
- Apple's own photo picker opens, so the app never asks to see the whole library.
- HEIC, JPEG and PNG photos work.

### 2. The editor

- The photo fills the screen. Tapping a part highlights it briefly and brings up its tools.
- The bar at the bottom has Auto, Face, Crop, Background, Light and Remove.
- At the top are Close, Undo, Redo and Save.
- Changes show at once. There is no Apply button, because everything can be undone.
- Pressing and holding the photo shows the original. A visible Compare button does the same.
- Two fingers zoom and move the photo at any time.
- If there is no face, the Face button says so in one sentence and the other tools keep working.

### 3. Smart crop

| Group | Shapes |
|---|---|
| Social media | Post 4:5, Grid 3:4, Square 1:1, Story 9:16, Video cover 16:9, Profile picture (square with a round preview) |
| Print | 10 × 15 cm, 13 × 18 cm, 20 × 30 cm, A4, with a warning when the print would look blurry |
| Wallpaper | The exact shape of the device in use |
| ID photo | See the table below |
| Free | The original shape, or any shape by dragging the corners |

- Choosing a shape puts the person in the middle automatically.
- With several people, everyone near the camera stays in the picture. Tapping one person centres on that person only.
- Without a person, the main object is centred.
- If the person stands too close to the edge, the app offers **Fill background**. It adds a soft copy of the background on the empty side, so the person ends up in the middle and nothing more is cut off.
- The user can always move and zoom the photo inside the frame.

**Done when:** the middle of the face is at most 2% of the picture width away from the centre whenever the photo has enough room, and no face in the front group is ever cut.

**ID photos.** A head outline shows where the face belongs, and all retouching is switched off, because many authorities reject edited photos. The app says that the user must check their authority's own rules. Primer offers only documents whose size and head position come from an official source:

| Document | Size | Head position | Checked on 22 December 2026 |
|---|---|---|---|
| UK passport, printed | 35 × 45 mm | 29 to 34 mm from crown to chin | [gov.uk](https://www.gov.uk/photos-for-passports/photo-requirements). For online applications the UK asks for uncropped photos. |
| Schengen visa | 35 × 45 mm | At least 13 mm from eyes to chin | [Czech foreign ministry](https://mzv.gov.cz/jnp/en/information_for_aliens/supporting_documents_overview/photo.html). Other countries may add rules. |
| US passport | 2 × 2 inches (51 × 51 mm) | 1 to 1 3/8 inches (25 to 35 mm) from chin to top of head | [travel.state.gov](https://travel.state.gov/en/passports/apply/help/photos.html) |

- Primer aims for the middle of each range: 31.5 mm for the UK and 30 mm for the US. For the Schengen visa it aims for 16 mm from eyes to chin, safely above the minimum. It assumes that the eyes sit halfway between the top of the head and the chin.
- The saved photo has exactly the document's size at 600 pixels per inch, such as 827 × 1,063 pixels for 35 × 45 mm, and says so in its photo details, so it prints at the right size.
- When the head is too large for the photo, Primer says to take one from a little further away. Without a face, it says to use a photo that faces the camera.
- **Turkish passport and ID card:** not offered yet. A [Turkish consulate](https://newyork-bk.mfa.gov.tr/Content/assets/consulate/images/localCache/1/e4de8dcf-3c57-42d8-adae-46d1352f1cfc.pdf) gives the size, 50 × 60 mm, but no head position. The format comes back once an official source for the head position is found.

Germany has not accepted private phone photos for passports and ID cards [since May 2025](https://brandenburg.de/de/25107), so the app does not offer a German format.

### 4. Auto fix, light and filters

- **Auto** corrects light, colour and a tilted horizon in one tap. A second tap switches it off again.
- **Light** has four sliders: Brightness, Contrast, Warmth and Colour.
- Eight filters, each with a strength slider.

### 5. Makeup

- Lipstick, blush, eyeshadow, eyeliner and eyebrows. Every shade has a name, so nobody has to rely on seeing the colour.
- Six finished looks, from Natural to Bold, each with one strength slider.
- Everything starts subtle.
- With several faces, tapping a face selects it.
- If a face is turned away or covered, the app says so instead of painting in the wrong place.

**Done when:** skin and lip texture stay visible at full strength, teeth and the skin around the lips stay clean, and all shades pass on all ten skin tones.

### 6. Skin, teeth and eyes

- **Spots:** tap a spot and it disappears.
- **Even skin** and **Dark circles:** one slider each. Pores and lines stay visible even at the maximum.
- **Whiten teeth**, **Brighten eyes** and **Fix red eyes.** The maximum is limited so the result never looks artificial.

### 7. Background

- **Blur** with a strength slider, a plain **Colour**, or another **Photo**.
- Works for people. Without a person, it works for the main object, such as a pet or a product.

**Done when:** hair edges look natural in ten real test photos and there is no glowing outline around the person.

### 8. Remove objects

- Draw a circle around something with a finger and it disappears. The gap is filled with matching parts of the same photo.
- It works best for small things on sky, sand, grass or walls. For anything larger than about 5% of the photo, the app says it cannot remove it cleanly and suggests cropping.

### 9. Many photos at once

- Choose up to 50 photos and apply one look, light setting, filter, crop shape or background to all of them.
- Faces and crops are found again in every photo. Spots and removed objects are not copied, because they are somewhere else in each photo.
- Every result can be adjusted on its own. If one photo fails, the app names it and saves the rest.

### 10. Inside Apple Photos

- Primer appears under Edit in Apple's Photos app with the same tools.
- Apple Photos keeps the original, so Revert always works, and an edit can be continued later.

### 11. Save and share

- Save puts a new copy into Photos and never changes the original. The confirmation has a Share button.
- The copy keeps its date, place and camera details, as in Apple Photos.
- Recent edits stay on the device. They can be reopened, changed or deleted.

## iPhone, iPad and Mac

| Device | Layout |
|---|---|
| iPhone | Tools below the photo, within reach of the thumb |
| iPad, unfolded iPhone Duo, Mac | Tools beside the photo, so the photo stays large |
| iPad extra | Apple Pencil for circling objects and tapping spots |
| Mac extra | Mouse, trackpad, keyboard shortcuts, and dragging a photo into the window |

## Left out

- **Suggested but not chosen:** hair colour, live camera makeup, text, stickers and collages.
- **Not discussed yet, so not planned:** reshaping faces or bodies, videos and RAW files.

## Open questions for the owner

1. **Name.** One web search found no photo app called Primer. Nobody has checked the App Store itself or trademarks yet. This must happen before publishing.
2. **Precision of the face points.** Apple finds 76 points on a face, and developers report shifted points on iOS 26. Milestone 1 of the plan measures this on the owner's phone. If it is not good enough, there are two ways out: simpler makeup, or one Google model with a licence that allows commercial use. The second would change rule 4.
3. **ID sizes.** The unconfirmed values above must be checked with the official sources before the ID feature is released.
