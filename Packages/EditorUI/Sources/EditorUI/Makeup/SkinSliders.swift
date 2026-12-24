import SwiftUI

/// Even skin and Dark circles, one slider each. Both start at nothing.
struct SkinSliders: View {
    let model: EditorModel

    var body: some View {
        if let face = model.makeupSession.face {
            VStack(spacing: 8) {
                RecipeSlider(
                    model: model, name: "Even skin", range: 0...1,
                    value: \.retouch[face].evenSkin)
                RecipeSlider(
                    model: model, name: "Dark circles", range: 0...1,
                    value: \.retouch[face].darkCircles)
            }
            .padding(.horizontal)
        }
    }
}
