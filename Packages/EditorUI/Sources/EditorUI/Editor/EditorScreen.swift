import SwiftUI

/// The editor: Close, Undo, Redo and Save at the top, the photo in the middle, and the tools
/// below it, within reach of the thumb.
///
/// More tools come with the later milestones, and each adds its button to the bottom.
struct EditorScreen: View {
    @Bindable var model: EditorModel

    /// Where the editor runs, which decides the buttons at the top.
    var place = EditorPlace.app

    let close: () -> Void

    @Environment(\.displayScale) private var displayScale

    /// The window's size in points, which on iPhone and iPad is the screen's.
    @State private var window = CGSize.zero

    var body: some View {
        VStack(spacing: 0) {
            EditorTopBar(model: model, place: place, close: close)
            if model.isCropping {
                CropCanvas(model: model)
                CropHint(model: model)
                    .padding(.top, 8)
                CropShapePicker(
                    model: model, screen: ScreenPixels.size(window: window, scale: displayScale)
                )
                .padding(.top, 8)
            } else if model.openTool == .remove {
                RemoveCanvas(model: model)
                RemovePanel(model: model)
                    .padding(.top, 8)
            } else {
                ZoomablePhoto(
                    picture: model.shownPicture, isComparing: $model.isComparing,
                    isDrawing: model.isDrawingPreview
                ) { position in
                    Task { await model.tapped(at: model.photoPosition(ofShown: position)) }
                }
                if model.openTool == .light {
                    LightPanel(model: model)
                        .padding(.top, 8)
                }
                if model.openTool == .filters {
                    FiltersPanel(model: model)
                        .padding(.top, 8)
                }
                if model.openTool == .face {
                    MakeupPanel(model: model)
                        .padding(.top, 8)
                }
                if model.openTool == .background {
                    BackgroundPanel(model: model)
                        .padding(.top, 8)
                }
            }
            EditorToolBar(model: model)
        }
        .background {
            Color.clear
                .ignoresSafeArea()
                .onGeometryChange(for: CGSize.self) {
                    $0.size
                } action: {
                    window = $0
                }
        }
        .navigationBarBackButtonHidden(true)
        .task { await model.drawPreviews() }
        .sheet(isPresented: isShowingSaved) {
            SavedConfirmation(shareable: savedCopy, done: model.finishSaving)
        }
        .alert(Text(problemText, bundle: .module), isPresented: isShowingProblem) {
            Button {
                model.finishSaving()
            } label: {
                Text("OK", bundle: .module)
            }
        }
    }

    private var savedCopy: URL? {
        guard case .saved(let shareable) = model.saving else { return nil }
        return shareable
    }

    private var isShowingSaved: Binding<Bool> {
        Binding {
            if case .saved = model.saving { true } else { false }
        } set: { isShown in
            if !isShown { model.finishSaving() }
        }
    }

    private var isShowingProblem: Binding<Bool> {
        Binding {
            model.saving == .refusedByUser || model.saving == .failed
        } set: { isShown in
            if !isShown { model.finishSaving() }
        }
    }

    private var problemText: LocalizedStringKey {
        if model.saving == .refusedByUser {
            "To save, allow Primer to add photos in Settings, under Privacy."
        } else {
            "The photo couldn't be saved. Try again, or free up some space."
        }
    }
}

/// Where the editor runs.
enum EditorPlace {
    /// In Primer itself: Close and Save at the top.
    case app
    /// On one of many photos: Done at the top, and everything is saved together later.
    case batch
    /// Inside Apple's Photos app, which has its own Cancel and Done.
    case photos
}
