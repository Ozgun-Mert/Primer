# Primer: rules for AI agents and developers

Primer is a photo editor for iPhone, iPad and Mac, for people who have never edited a photo. The owner has no Mac, so everything Apple-specific is built and tested on GitHub's Macs.

## Where things are

| Path | What it is |
|---|---|
| `docs/SPEC.md` | What the app does, and every decision the owner made |
| `docs/ARCHITECTURE.md` | How it works inside |
| `docs/PLAN.md` | The tasks, in order |
| `docs/BUILDING.md` | Building and installing without a Mac |
| `Packages/EditCore` | Decisions and maths. Plain Swift that also runs on Linux |
| `Packages/PhotoEngine` | Opens, analyses, draws and saves photos |
| `Packages/EditorUI` | Screens and controls |
| `App`, `PhotosExtension` | Thin shells that start EditorUI |
| `AppUITests` | Tests that tap through the app like a person |

The code folders appear during milestone 0 of the plan.

## Fixed rules

Only the owner can change these. If a task seems to need an exception, stop and ask.

1. **Full quality.** A saved photo keeps the resolution, colours, HDR and photo details of the original.
2. **Offline.** No network code of any kind.
3. **Free.** No ads, purchases, accounts or watermarks.
4. **Safe for commercial use.** The app contains only our own code and Apple's frameworks: no outside packages, no AI model files. Object removal works without AI.
5. **Three taps** at most for every common task in `docs/SPEC.md`.
6. **Every skin tone** gets natural results.
7. **Usable by everyone:** VoiceOver, the largest text size and strong contrast work on every screen.

## How we work

- One milestone from the plan is one branch and one pull request, and each task in it is one or more commits. Never commit or push to `main`, and never merge. The owner merges.
- Every feature comes with its tests in the same pull request. A bug fix starts with a test that fails.
- Write code that a newcomer understands on first reading. When a file or function hits a limit in `.swiftlint.yml`, split it up. Never raise a limit or switch off a rule to get CI green.
- When CI is red, fix the cause. Never delete, skip or loosen a test.
- A pull request explains in plain words what changed, shows screenshots of anything visible, and lists what the owner should try on the phone.
- Get EditCore green on Linux before using a Mac. Mac minutes are limited while the repository is private, and draft pull requests don't use any, so keep a pull request in draft until it is ready for the Mac.
- The repository may be public. Never put photos of real people, names, keys or passwords into code, tests, logs or screenshots.
- If the spec doesn't answer a question, ask the owner and write the answer into `docs/SPEC.md`.

## Commands

Run them from the top folder. The Docker commands work in Claude's cloud sessions, on Windows and on Linux. On Windows, write `python` instead of `python3`.

| What | Command |
|---|---|
| Check the fixed rules | `python3 scripts/check_rules.py` |
| Test the rule checker | `python3 -m unittest discover -s scripts/tests` |
| Test EditCore | `docker run --rm -v "$PWD:/app" -w /app swift:6.4-bookworm swift test --package-path Packages/EditCore` |
| Format all code | `docker run --rm -v "$PWD:/app" -w /app swift:6.4-bookworm swift format --in-place --recursive .` |
| Check the structure | `docker run --rm -v "$PWD:/app" -w /app ghcr.io/realm/swiftlint:0.65.1 lint --strict` |
| Build and test the app | Mark the pull request as ready for review, then read the CI job "App" |

## Read before you edit

| When you touch | Read first |
|---|---|
| Any Swift file | `.claude/rules/swift-code.md` |
| `PhotoEngine`, `EditCore` | `.claude/rules/photo-quality.md` |
| Anything the user sees | `.claude/rules/interface.md` |
| Tests | `.claude/rules/tests.md` |
| Packages, tools, models, `project.yml`, CI | `.claude/rules/outside-code.md` |
