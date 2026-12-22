---
paths:
  - "**/Tests/**"
  - "AppUITests/**"
  - "scripts/tests/**"
---

# Tests

- Use Swift Testing for logic and XCTest only for tests that tap through the app.
- A test name is a sentence about behaviour: `personNearTheEdgeStaysInThePhoto`.
- Test EditCore with normal, extreme and random input. It runs on Linux, so there is no reason to skip a case.
- Some Vision requests don't run in the simulator. Tests of drawing and screens use `RecordedFindings` instead of real detection.
- Compare pictures by numbers with a tolerance. Compare bytes only where the bytes must match.
- Test pictures are made by code and at most 512 pixels wide, unless the test is about large photos.
- Never add a photo of a real person. Private test photos belong in `PrivatePhotos/`, which Git ignores.
- Every makeup and skin tool runs on all ten skin tones listed in `docs/ARCHITECTURE.md`.
- Tests that tap through the app count the taps and fail above three. They run Apple's accessibility audit on every screen.
- Attach screenshots as PNG data, so the owner can open them on Windows.
- If a test sometimes fails, find out why. Don't repeat it until it passes.
