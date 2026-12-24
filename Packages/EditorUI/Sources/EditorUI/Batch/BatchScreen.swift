import SwiftUI

/// Many photos at once: edit the first, adjust any one on its own, then save them all.
struct BatchScreen: View {
    @Bindable var model: BatchModel
    let close: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Button(action: close) {
                    Text("Close", bundle: .module).frame(minHeight: 44)
                }
                .buttonStyle(.bordered)
                switch model.saving {
                case .notStarted:
                    choosing
                case .inProgress(let done, let total):
                    BatchProgress(done: done, total: total, cancel: model.cancelSaving)
                case .finished(let saved, let failed):
                    BatchResult(saved: saved, failed: failed, done: close)
                }
            }
            .padding()
        }
        .navigationBarBackButtonHidden(true)
        .navigationDestination(isPresented: isEditing) {
            if let editor = model.editor {
                EditorScreen(model: editor, place: .batch) { model.finishEditing() }
            }
        }
    }

    private var choosing: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("\(model.entries.count) photos", bundle: .module)
                .font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Text(
                "Edit the first photo, and Primer uses the same changes on all of them. Tap a photo to adjust it on its own.",
                bundle: .module
            )
            .fixedSize(horizontal: false, vertical: true)
            Button {
                Task { await model.editShared() }
            } label: {
                Text("Edit the first photo", bundle: .module)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.bordered)
            BatchGrid(model: model)
            Button {
                model.saveAll()
            } label: {
                Text("Save all \(model.entries.count)", bundle: .module)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(.background)
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var isEditing: Binding<Bool> {
        Binding {
            model.editor != nil
        } set: { isShown in
            if !isShown { model.finishEditing() }
        }
    }
}

/// The chosen photos as numbered buttons. A photo adjusted on its own says so in words.
struct BatchGrid: View {
    let model: BatchModel

    @ScaledMetric(relativeTo: .body) private var narrowest = 110.0

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: narrowest), spacing: 8)], spacing: 8) {
            ForEach(model.entries) { entry in
                Button {
                    Task { await model.adjust(entry.number) }
                } label: {
                    VStack(spacing: 4) {
                        Text("Photo \(entry.number)", bundle: .module)
                        if entry.adjusted != nil {
                            Text("Adjusted", bundle: .module).font(.caption)
                        }
                    }
                    // With large text, the words wrap and the button grows instead of
                    // cutting them off.
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 60)
                }
                .buttonStyle(.bordered)
            }
        }
    }
}

/// The progress of saving, with Cancel.
struct BatchProgress: View {
    let done: Int
    let total: Int
    let cancel: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ProgressView(value: Double(done), total: Double(max(total, 1))) {
                Text("Saved \(done) of \(total)", bundle: .module)
            }
            Button(action: cancel) {
                Text("Cancel", bundle: .module).frame(minHeight: 44)
            }
            .buttonStyle(.bordered)
        }
    }
}

/// How saving went, naming every photo that couldn't be saved.
struct BatchResult: View {
    let saved: Int
    let failed: [Int]
    let done: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Photos saved: \(saved)", bundle: .module)
                .font(.title2.weight(.semibold))
            ForEach(failed, id: \.self) { number in
                Label {
                    Text(
                        "Photo \(number) couldn't be saved. Try it again on its own.",
                        bundle: .module)
                } icon: {
                    Image(systemName: "exclamationmark.triangle")
                }
            }
            Button(action: done) {
                Text("Done", bundle: .module)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(.background)
            }
            .buttonStyle(.borderedProminent)
        }
    }
}
