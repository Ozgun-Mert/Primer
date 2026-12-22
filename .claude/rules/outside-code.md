---
paths:
  - "**/Package.swift"
  - "project.yml"
  - ".github/workflows/**"
  - "scripts/**"
---

# Code, tools and files from others

**Inside the app:** only our own code and Apple's frameworks. That rules out:

- Swift packages from the internet and ready-made binaries
- AI model files
- fonts, icons, sounds and photos made by others
- code copied from articles, forums or other repositories, even short pieces

Apple's SF Symbols are fine for buttons, but Apple doesn't allow them in the app icon or logo.

**Methods from research papers** are fine when we write the code ourselves. Look for patents first. PatchMatch is off limits, see section 10 of `docs/ARCHITECTURE.md`.

**Tools that never ship with the app** need a licence that allows commercial use, such as MIT, BSD or Apache 2.0, and the owner's OK. In use today:

| Tool | Licence |
|---|---|
| XcodeGen | MIT |
| SwiftLint | MIT |
| swift-format, part of Swift | Apache 2.0 |

**Names:** never use Photoshop or another brand in the app's name, icon or advertising.

`scripts/check_rules.py` finds outside packages, AI models, network code and imports that break the building blocks. When it complains, change the code, not the checker.
