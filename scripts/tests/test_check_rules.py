"""Tests for check_rules.py. Usage: python3 -m unittest discover -s scripts/tests"""

import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import check_rules


class CheckRulesTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)

    def write(self, name, text=""):
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text, encoding="utf-8")

    def assert_fine(self):
        self.assertEqual(list(check_rules.find_problems(self.root)), [])

    def assert_one_problem(self, *expected_parts):
        problems = list(check_rules.find_problems(self.root))
        self.assertEqual(len(problems), 1, problems)
        for part in expected_parts:
            self.assertIn(part, problems[0])

    # Imports

    def test_apple_frameworks_are_fine(self):
        self.write("Packages/PhotoEngine/Sources/Find.swift", "import EditCore\nimport Vision\n")
        self.write("Packages/EditorUI/Sources/Editor.swift", "import PhotoEngine\nimport SwiftUI\n")
        self.write("App/PrimerApp.swift", "import EditorUI\nimport SwiftUI\n")
        self.assert_fine()

    def test_an_outside_module_is_reported_with_its_line(self):
        self.write("App/PrimerApp.swift", "import SwiftUI\nimport Alamofire\n")
        self.assert_one_problem("App/PrimerApp.swift:2", "Alamofire")

    def test_edit_core_stays_free_of_apple_only_frameworks(self):
        self.write("Packages/EditCore/Sources/Crop.swift", "import CoreImage\n")
        self.assert_one_problem("CoreImage")

    def test_the_engine_does_not_know_the_screens(self):
        self.write("Packages/PhotoEngine/Sources/Draw.swift", "import EditorUI\n")
        self.assert_one_problem("EditorUI")

    def test_tests_may_import_their_own_package(self):
        self.write("Packages/EditCore/Tests/CropTests.swift", "import Testing\n@testable import EditCore\n")
        self.assert_fine()

    def test_every_way_to_write_an_import_is_recognised(self):
        for line in (
            "@testable import Alamofire",
            "@preconcurrency import Alamofire",
            "@_spi(Hidden) import Alamofire",
            "internal import Alamofire",
            "import struct Alamofire.Session",
            "    import Alamofire  // indented",
        ):
            with self.subTest(line):
                self.write("App/PrimerApp.swift", line)
                self.assert_one_problem("Alamofire")

    def test_a_swift_file_outside_the_building_blocks_is_reported(self):
        self.write("Helpers/Stuff.swift", "import Foundation\n")
        self.assert_one_problem("Helpers/Stuff.swift", "building block")

    # Offline

    def test_network_code_is_reported(self):
        for line in ("URLSession.shared", 'let address = "https://example.com"', "AsyncImage(url: link)"):
            with self.subTest(line):
                self.write("App/PrimerApp.swift", line)
                self.assert_one_problem("App/PrimerApp.swift:1", "rule 2")

    def test_comments_may_mention_the_network(self):
        self.write("App/PrimerApp.swift", "/// See https://example.com\nlet a = 1  // no URLSession here\n")
        self.assert_fine()

    def test_network_permission_is_reported(self):
        self.write("App/Primer.entitlements", "<key>com.apple.security.network.client</key>\n")
        self.assert_one_problem("network access")

    # Nothing from others inside the app

    def test_outside_packages_are_reported(self):
        for name, text in (
            ("Packages/EditCore/Package.swift", '.package(url: "https://example.com/a", from: "1.0.0")'),
            ("Packages/EditCore/Package.swift", '.package(id: "someone.package", from: "1.0.0")'),
            ("Packages/EditCore/Package.swift", '.binaryTarget(name: "A", path: "A.zip")'),
            ("project.yml", "    url: https://example.com/a"),
            ("project.yml", "    github: someone/package"),
        ):
            with self.subTest(text):
                self.write("Packages/EditCore/Package.swift")
                self.write("project.yml")
                self.write(name, text)
                self.assert_one_problem(name, "outside packages")

    def test_our_own_packages_are_fine(self):
        self.write("Packages/PhotoEngine/Package.swift", 'import PackageDescription\n.package(path: "../EditCore")\n')
        self.write("project.yml", "packages:\n  EditCore:\n    path: Packages/EditCore\n")
        self.assert_fine()

    def test_other_package_managers_are_reported(self):
        self.write("Podfile")
        self.assert_one_problem("Podfile")

    def test_an_ai_model_folder_is_reported_once(self):
        self.write("App/Face.mlpackage/Data/weights.mlmodel")
        self.assert_one_problem("App/Face.mlpackage", "AI model")

    def test_build_results_and_hidden_folders_are_ignored(self):
        self.write(".claude/worktrees/task/App/PrimerApp.swift", "import Alamofire\n")
        self.write("Packages/EditCore/.build/Generated.swift", "import Alamofire\n")
        self.write("Primer.xcodeproj/Tool.swift", "import Alamofire\n")
        self.assert_fine()


if __name__ == "__main__":
    unittest.main()
