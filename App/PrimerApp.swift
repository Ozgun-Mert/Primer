import EditorUI
import SwiftUI

/// Starts Primer on iPhone, iPad and Mac. All screens and menus live in EditorUI.
@main
struct PrimerApp: App {
    var body: some Scene {
        WindowGroup {
            StartScreen()
        }
        .commands { PrimerCommands() }
    }
}
