import SwiftUI

/// The editor: Close, Undo, Redo and Save at the top, the photo in the middle, and the tools
/// below it, within reach of the thumb. On wide screens, the tools stand beside the photo.
struct EditorScreen: View {
    @Bindable var model: EditorModel

    /// Where the editor runs, which decides the buttons at the top.
    var place = EditorPlace.app

    let close: () -> Void

    @Environment(\.displayScale) private var displayScale

    /// The window's size in points, which on iPhone and iPad is the screen's.
    @State private var window = CGSize.zero

    /// From this width on, the tools stand beside the photo, so the photo stays large. That
    /// covers iPad, the unfolded iPhone Duo and Mac windows, whatever the device is called.
    static let wideWidth = 700.0

    /// The width of the tools beside the photo.
    static let toolsWidth = 380.0

    private var isWide: Bool {
        window.width >= Self.wideWidth
    }

    var body: some View {
        VStack(spacing: 0) {
            EditorTopBar(model: model, place: place, close: close)
            if isWide {
                HStack(spacing: 0) {
                    photo
                    Divider()
                    VStack(spacing: 0) {
                        // A scroll view only where the panel doesn't fit: its soft fading
                        // edges lowered the contrast of the words there below what the
                        // accessibility audit allows.
                        ViewThatFits(in: .vertical) {
                            VStack(spacing: 0) {
                                panel.padding(.vertical, 8)
                                Spacer(minLength: 0)
                            }
                            ScrollView {
                                panel.padding(.vertical, 8)
                            }
                            .scrollEdgeEffectHidden(true, for: .all)
                        }
                        EditorToolBar(model: model, isWide: true)
                    }
                    .frame(width: Self.toolsWidth)
                }
            } else {
                photo
                panel.padding(.top, 8)
                EditorToolBar(model: model, isWide: false)
            }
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
        .focusedSceneValue(\.editorFocus, EditorFocus(model: model, place: place))
        #if os(iOS)
            // A double tap on Apple Pencil takes back the last change, next to every finger
            // gesture, which stays as it is.
            .onPencilDoubleTap { _ in model.undo() }
        #endif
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

    /// The photo, or the canvas of the open tool that draws on it.
    @ViewBuilder private var photo: some View {
        if model.isCropping {
            CropCanvas(model: model)
        } else if model.openTool == .remove {
            RemoveCanvas(model: model)
        } else {
            ZoomablePhoto(
                picture: model.shownPicture, isComparing: $model.isComparing,
                isDrawing: model.isDrawingPreview
            ) { position in
                Task { await model.tapped(at: model.photoPosition(ofShown: position)) }
            }
        }
    }

    /// The controls of the open tool.
    @ViewBuilder private var panel: some View {
        switch model.openTool {
        case .crop:
            VStack(spacing: 8) {
                CropHint(model: model)
                CropShapePicker(
                    model: model, screen: ScreenPixels.size(window: window, scale: displayScale))
            }
        case .remove: RemovePanel(model: model)
        case .light: LightPanel(model: model)
        case .filters: FiltersPanel(model: model)
        case .face: MakeupPanel(model: model)
        case .background: BackgroundPanel(model: model)
        case nil: EmptyView()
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
