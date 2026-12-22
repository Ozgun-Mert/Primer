import EditorUI
import SwiftUI

/// Starts Primer on iPhone, iPad and Mac. All screens live in EditorUI.
@main
struct PrimerApp: App {
    var body: some Scene {
        WindowGroup {
            StartScreen()
        }
    }
}
