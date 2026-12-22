# Primer: the plan

[SPEC.md](SPEC.md) says what we build and [ARCHITECTURE.md](ARCHITECTURE.md) says how. This file is the order of work.

## How to work through it

- Work from top to bottom. One milestone is one branch and one pull request, and the owner merges it. Each task in it is one or more commits.
- A task is done when its tests are in the same commits, CI is green and its "Done when" is true.
- A milestone is done when the owner has tried it. Rows marked **You** are for the owner.

To start a milestone, open a Claude cloud session on this repository and paste this, with the right number:

```text
Read AGENTS.md, then do milestone 0 from docs/PLAN.md. Open one pull request for it, commit each task, and explain it in plain words.
```

## Before milestone 0

| Task | What | Done when |
|---|---|---|
| **You** | Read [SPEC.md](SPEC.md) and say what should change | The spec describes the app you want |
| **You** | Get these files onto the `main` branch on GitHub, because cloud sessions only see what is there | The files show up on GitHub |
| **You** | Follow "One-time setup" in [BUILDING.md](BUILDING.md) | A cloud session can open the repository |

## Milestone 0: Starter app

Goal: an empty app on your iPhone, and CI that really builds it. The CI file was written before any app existed, so expect to correct it here.

| Task | What to build | Done when |
|---|---|---|
| 0.1 | The `EditCore` package with `EditRecipe`, undo and redo, and their tests | The CI job "Core logic" runs for the first time and is green |
| 0.2 | `project.yml`, the packages `PhotoEngine` and `EditorUI`, the folders `App` and `AppUITests`. The app shows one button, "Choose a photo" | The CI job "App" builds for iPhone, iPad and Mac, and its screenshots can be downloaded |
| 0.3 | A second workflow, "Build for my devices", that is started by hand. It makes `Primer.ipa` for iPhone and iPad, and a zipped Mac app | Both files can be downloaded from GitHub |
| **You** | Install `Primer.ipa` with the steps in [BUILDING.md](BUILDING.md) | The empty app opens on your iPhone |

## Milestone 1: Find out early

Goal: know whether Apple's face detection is good enough before building makeup on it.

| Task | What to build | Done when |
|---|---|---|
| 1.1 | `PhotoFindings` in EditCore, `PeopleFinder` in PhotoEngine, and the one function that converts Vision's positions | The conversion is tested, and CI lists which Vision requests work on GitHub's Mac |
| 1.2 | A test screen that only exists in test builds. It draws the face points and masks on a chosen photo, with the old and the new face request side by side | It runs on your iPhone |
| 1.3 | A button on that screen that exports positions as `RecordedFindings`, without the photo | Five recorded examples are used by tests |
| **You** | Try about ten photos: light and dark skin, glasses, a side view, a smile with teeth, a group, someone near the edge. Look whether the lines sit exactly on lips and eyes | Your decision is written in SPEC.md: Apple's points are good enough, or not |

Your photos stay on your phone. The repository may be public, so no photo of a real person goes to GitHub.

## Milestone 2: Open, compare and save

| Task | What to build | Done when |
|---|---|---|
| 2.1 | `PhotoFile`: opens HEIC, JPEG and PNG and keeps the original bytes and details | Tests with computer-made pictures pass |
| 2.2 | `Renderer` and saving | Every check in ARCHITECTURE.md, section 4, passes |
| 2.3 | The editor screen: zoom, compare, undo, redo, save, share | The accessibility audit passes on iPhone and iPad |
| 2.4 | Recent edits | A closed edit can be continued and deleted |
| **You** | Save a photo and compare it with the original in Apple Photos: size, date, place, brightness | You see no difference |

## Milestone 3: Smart crop

| Task | What to build | Done when |
|---|---|---|
| 3.1 | `CropPlanner` in EditCore | Every test case in ARCHITECTURE.md, section 6, passes on Linux |
| 3.2 | The crop screen with social media shapes. Tapping a person centres on that person | A centred story takes two taps |
| 3.3 | Print and wallpaper shapes, with the warning for blurry prints | The warning appears below 200 pixels per inch |
| 3.4 | ID photos: head outline, retouching switched off, exact output size | Every size and head position has an official source in SPEC.md |
| **You** | Try one person, a group, and someone at the edge | The right people end up in the middle |

Fill background comes in milestone 7. Until then the app does not show that button.

## Milestone 4: Auto fix, light and filters

| Task | What to build | Done when |
|---|---|---|
| 4.1 | Auto: light, colour and tilted horizon | One tap switches it on, a second tap off |
| 4.2 | The four light sliders | Middle position changes nothing at all |
| 4.3 | Eight filters with a strength slider | Strength zero changes nothing at all |
| **You** | Try Auto on ten ordinary photos | Most look better and none look worse |

## Milestone 5: Makeup

| Task | What to build | Done when |
|---|---|---|
| 5.1 | The colour maths and the list of shades in EditCore | All shades pass on all ten skin tones, on Linux |
| 5.2 | Areas from the face points: lips without the mouth opening, cheeks, eyelids, eyebrows. Hair, fingers and glasses are skipped | Tests with recorded findings pass |
| 5.3 | Lipstick and blush | Pixels outside the area stay unchanged |
| 5.4 | Eyeshadow, eyeliner and eyebrows | Pixels outside the area stay unchanged |
| 5.5 | Tap a part of the photo to open its tools, also with several faces | Lipstick takes two taps |
| 5.6 | Six looks with one strength slider | A look takes two taps |
| **You** | Try it on people with different skin tones, with their permission | It looks natural on everyone |

## Milestone 6: Skin, teeth and eyes

| Task | What to build | Done when |
|---|---|---|
| 6.1 | Remove a spot by tapping it | It takes three taps, and pixels further away stay unchanged |
| 6.2 | Even skin and dark circles | At least 60% of the fine skin detail remains at the maximum |
| 6.3 | Teeth, eyes and red eyes | Gums, lips and skin stay unchanged |
| **You** | Compare before and after at full zoom | Skin still looks like skin |

## Milestone 7: Background

| Task | What to build | Done when |
|---|---|---|
| 7.1 | Masks for people and objects with fine edges | Edges fit test shapes to within two pixels |
| 7.2 | Blur | No glowing outline around a bright person on a dark background, and the reverse |
| 7.3 | Plain colour and another photo | Swapping takes three taps |
| 7.4 | Fill background, connected to Crop | A person at the edge ends up in the middle |
| **You** | Try ten photos, some with curly or flying hair | The edges look natural |

## Milestone 8: Remove objects

| Task | What to build | Done when |
|---|---|---|
| 8.1 | `PatchFill` in EditCore | On Linux: stripes continue across the gap, and plain areas leave no trace |
| 8.2 | Copying at full size and blending the seams | Pixels outside the gap stay unchanged |
| 8.3 | Circling with a finger, the magnifier, the limit for large areas, a cancel button | It takes two taps |
| **You** | Remove something from sky, sand, grass and a wall | You can't tell where it was |

## Milestone 9: Many photos and Apple Photos

| Task | What to build | Done when |
|---|---|---|
| 9.1 | Use one recipe on many photos, one after the other | One broken photo doesn't stop the rest, and memory use stays level |
| 9.2 | The screens for choosing, progress and adjusting single results | The accessibility audit passes |
| 9.3 | The extension for Apple Photos with the same editor | Revert works, and an edit can be continued later |
| **You** | Edit 20 holiday photos in one go, and one photo inside Apple Photos | Both feel easy |

## Milestone 10: iPad, Mac and iPhone Duo

The app builds for all of them from milestone 0. This milestone makes it feel at home there.

| Task | What to build | Done when |
|---|---|---|
| 10.1 | Tools beside the photo on wide screens | CI makes screenshots of narrow and wide layouts |
| 10.2 | Apple Pencil for circling and spots | It works next to finger gestures |
| 10.3 | Mac menus, keyboard shortcuts, dragging a photo into the window | Every tool works without touch |
| **You** | Try it on an iPad, and on a Mac if you can borrow one | Nothing feels like a stretched phone app |

## Milestone 11: Ready for other people

| Task | What to build | Done when |
|---|---|---|
| 11.1 | The tap test for all ten common tasks in SPEC.md | No task takes more than three taps |
| 11.2 | A full pass with VoiceOver and the largest text size | Every tool can be used with both |
| **You** | Give the app to five people who never edit photos. Ask for three tasks, don't help, and write down where they get stuck | You have a list |
| 11.3 | Fix what they struggled with | A second round goes smoothly |
| 11.4 | App icon and privacy manifest | The owner likes the icon |
| **You** | Check the name in the App Store and as a trademark | The name is free, or you picked another |

After this, the app is finished for your own devices. Publishing it is described under "Going to the App Store" in [BUILDING.md](BUILDING.md).
