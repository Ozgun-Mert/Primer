---
paths:
  - "Packages/EditorUI/**"
  - "App/**"
  - "PhotosExtension/**"
  - "AppUITests/**"
---

# Screens for people who never edited a photo

**Touch**

- Every control is at least 44 × 44 points, with at least 8 points between controls.
- On narrow screens the main tools sit at the bottom, within reach of the thumb. Keep draggable things away from the screen edges, where iOS has its own swipes.
- One finger uses the tool. Two fingers always zoom and move the photo.
- Sliders react on their whole height, not only on the knob.
- When a finger covers its target, such as while circling an object, show a magnifier above it.
- Nothing depends on a hidden gesture. Whatever a long press or double tap does, a visible button does too.

**Simple**

- Three taps at most for every common task in `docs/SPEC.md`.
- Every icon has a label. Use everyday words: "Brightness" instead of "Exposure", "Warmth" instead of "White balance".
- No Apply buttons and no "Are you sure?", because everything can be undone. Ask only before deleting something for good.
- Every effect starts subtle and natural.
- When something doesn't work, say in one sentence what the user can do instead.

**For everyone**

- Every control has a VoiceOver label, including the parts of the photo ("Lips, button").
- Every screen works at the largest text size and has a contrast of at least 4.5 to 1.
- Colour is never the only sign. Every shade has a name.
- Respect Reduce Motion.

**Every device**

- Choose the layout by the available width, never by the name of the device. Narrow puts the tools below the photo, wide puts them beside it.
