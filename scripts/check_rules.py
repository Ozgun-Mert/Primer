"""Checks the fixed rules from docs/SPEC.md that a computer can check.

Usage: python3 scripts/check_rules.py
Prints one line per problem and fails if there is any.
"""

import re
import sys
from pathlib import Path

PHOTO_FRAMEWORKS = {
    "Accelerate", "CoreGraphics", "CoreImage", "Foundation", "ImageIO", "Metal",
    "Photos", "UniformTypeIdentifiers", "Vision", "os", "simd",
}
SCREEN_FRAMEWORKS = {
    "AppKit", "CoreGraphics", "CoreImage", "CoreTransferable", "Foundation", "MetalKit",
    "Observation", "PhotosUI", "SwiftUI", "UIKit", "UniformTypeIdentifiers", "os",
}
SHELL_IMPORTS = SCREEN_FRAMEWORKS | {"Photos", "EditCore", "PhotoEngine", "EditorUI"}

# The building blocks from docs/ARCHITECTURE.md, and what each of them may import.
ALLOWED_IMPORTS = {
    "Packages/EditCore": {"Foundation"},
    "Packages/PhotoEngine": PHOTO_FRAMEWORKS | {"EditCore"},
    "Packages/EditorUI": SCREEN_FRAMEWORKS | {"EditCore", "PhotoEngine"},
    "App": SHELL_IMPORTS,
    "PhotosExtension": SHELL_IMPORTS,
    "AppUITests": {"Foundation"},
}
TEST_FRAMEWORKS = {"Testing", "XCTest"}

FORBIDDEN_FILES = {
    ".mlmodel": "an AI model", ".mlpackage": "an AI model", ".mlmodelc": "an AI model",
    ".tflite": "an AI model", ".onnx": "an AI model",
    ".a": "a ready-made binary", ".dylib": "a ready-made binary",
    ".framework": "a ready-made binary", ".xcframework": "a ready-made binary",
    ".ttf": "a font", ".otf": "a font",
}
PACKAGE_LISTS = {"Podfile", "Cartfile"}
SKIPPED_FOLDERS = {"build", "DerivedData", "Primer.xcodeproj", "PrivatePhotos"}

# The "(?<!:)" keeps the slashes of web addresses such as https://example.com.
COMMENT = re.compile(r"(?<!:)//.*")
IMPORT = re.compile(
    r"\s*(?:@\w+(?:\(\w+\))?\s+)*"  # @testable, @_spi(Name)
    r"(?:(?:public|package|internal|fileprivate|private)\s+)?"
    r"import\s+(?:(?:struct|class|enum|protocol|func|var|let|typealias)\s+)?(\w+)"
)
NETWORK_CODE = re.compile(
    r"\b(?:URLSession|URLRequest|NWConnection|NWListener|NWPathMonitor|WKWebView|AsyncImage)\b"
    r"|https?://"
)
OUTSIDE_SWIFT_PACKAGE = re.compile(r"\b(?:url|id):|\.binaryTarget\(")
OUTSIDE_PROJECT_PACKAGE = re.compile(r"\s*(?:url|github):")
NETWORK_PERMISSION = "com.apple.security.network."


def find_problems(root):
    """Yields one sentence for every broken rule below the folder `root`."""
    for path in walk(root):
        name = path.relative_to(root).as_posix()
        if path.suffix in FORBIDDEN_FILES:
            yield f"{name}: {FORBIDDEN_FILES[path.suffix]} is not allowed (rule 4)."
        elif path.name in PACKAGE_LISTS:
            yield f"{name}: outside packages are not allowed (rule 4)."
        elif path.name == "Package.swift":
            yield from check_package_file(name, path.read_text(encoding="utf-8"))
        elif path.suffix == ".swift":
            yield from check_swift_file(name, path.read_text(encoding="utf-8"))
        elif path.name == "project.yml" or path.suffix in {".entitlements", ".plist"}:
            yield from check_settings_file(name, path.read_text(encoding="utf-8"))


def walk(folder):
    """Yields every visible file and folder, but doesn't look inside skipped or forbidden ones."""
    for path in sorted(folder.iterdir()):
        if path.name.startswith(".") or path.name in SKIPPED_FOLDERS:
            continue
        yield path
        if path.is_dir() and path.suffix not in FORBIDDEN_FILES:
            yield from walk(path)


def check_swift_file(name, text):
    allowed = allowed_imports(name)
    if allowed is None:
        yield f"{name}: belongs to no building block from docs/ARCHITECTURE.md."
        return
    for number, code in code_lines(text):
        found = IMPORT.match(code)
        if found and found.group(1) not in allowed:
            yield f"{name}:{number}: this part must not import {found.group(1)} (docs/ARCHITECTURE.md)."
        if NETWORK_CODE.search(code):
            yield f"{name}:{number}: network code is not allowed (rule 2)."


def check_package_file(name, text):
    for number, code in code_lines(text):
        if OUTSIDE_SWIFT_PACKAGE.search(code):
            yield f"{name}:{number}: outside packages are not allowed (rule 4)."


def check_settings_file(name, text):
    for number, line in enumerate(text.splitlines(), start=1):
        if NETWORK_PERMISSION in line:
            yield f"{name}:{number}: the app must not ask for network access (rule 2)."
        if name == "project.yml" and OUTSIDE_PROJECT_PACKAGE.match(line):
            yield f"{name}:{number}: outside packages are not allowed (rule 4)."


def code_lines(text):
    """Yields the number and the content of each line, without its comment."""
    for number, line in enumerate(text.splitlines(), start=1):
        yield number, COMMENT.sub("", line)


def allowed_imports(name):
    """Returns what the file may import, or None if it belongs to no building block."""
    for part, imports in ALLOWED_IMPORTS.items():
        if name.startswith(part + "/"):
            own_name = part.split("/")[-1]
            return imports | TEST_FRAMEWORKS | {own_name}
    return None


def main():
    problems = list(find_problems(Path(__file__).resolve().parent.parent))
    for problem in problems:
        print(problem)
    if problems:
        sys.exit(f"{len(problems)} broken rule(s). The rules are explained in docs/SPEC.md.")
    print("All fixed rules hold.")


if __name__ == "__main__":
    main()
