import SwiftUI

/// The photo, which two fingers zoom. While zoomed in, dragging moves it.
/// Pressing and holding shows the original, like the Compare button in its corner.
struct ZoomablePhoto: View {
    let picture: CGImage?
    @Binding var isComparing: Bool

    /// True while a change is still being drawn, which a small spinner shows.
    let isDrawing: Bool

    /// Closer than this, single pixels fill the screen, which helps nobody.
    private let largestZoom = 8.0

    @State private var zoom = 1.0
    @State private var zoomBeforeGesture = 1.0
    @State private var offset = CGSize.zero
    @State private var offsetBeforeGesture = CGSize.zero

    var body: some View {
        ZStack(alignment: .topTrailing) {
            photo
                .scaleEffect(zoom)
                .offset(offset)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
                .contentShape(Rectangle())
                .gesture(magnifying)
                .simultaneousGesture(dragging)
                .onLongPressGesture(minimumDuration: 0.3, perform: {}) { isPressing in
                    isComparing = isPressing
                }
            if zoom > 1 {
                fitButton
            }
        }
        .overlay(alignment: .bottomLeading) {
            compareButton
        }
        .overlay(alignment: .bottomTrailing) {
            if isDrawing {
                ProgressView()
                    .padding()
                    .accessibilityLabel(Text("Drawing the photo", bundle: .module))
            }
        }
    }

    private var compareButton: some View {
        Toggle(isOn: $isComparing) {
            Label {
                Text("Compare", bundle: .module)
            } icon: {
                Image(systemName: "square.split.2x1")
            }
            .frame(minHeight: 44)
        }
        .toggleStyle(.button)
        .buttonStyle(.bordered)
        // A solid backing in the screen's own colour keeps the word readable on light and dark
        // photos alike. A see-through one failed the contrast check.
        .background(.background, in: RoundedRectangle(cornerRadius: 8))
        .padding()
    }

    @ViewBuilder private var photo: some View {
        if let picture {
            Image(picture, scale: 1, label: Text(photoName, bundle: .module))
                .resizable()
                .scaledToFit()
        } else {
            ProgressView()
        }
    }

    private var photoName: LocalizedStringKey {
        isComparing ? "The original photo" : "Your photo"
    }

    /// The visible way back from zooming, so nobody has to know a gesture.
    private var fitButton: some View {
        Button {
            zoom = 1
            zoomBeforeGesture = 1
            offset = .zero
            offsetBeforeGesture = .zero
        } label: {
            Text("Show the whole photo", bundle: .module).frame(minHeight: 44)
        }
        .buttonStyle(.bordered)
        .padding()
    }

    private var magnifying: some Gesture {
        MagnifyGesture()
            .onChanged { value in
                zoom = min(max(zoomBeforeGesture * value.magnification, 1), largestZoom)
            }
            .onEnded { _ in
                zoomBeforeGesture = zoom
            }
    }

    private var dragging: some Gesture {
        DragGesture()
            .onChanged { value in
                guard zoom > 1 else { return }
                offset = CGSize(
                    width: offsetBeforeGesture.width + value.translation.width,
                    height: offsetBeforeGesture.height + value.translation.height
                )
            }
            .onEnded { _ in
                offsetBeforeGesture = offset
            }
    }
}
