#if DEBUG
    import PhotoEngine
    import PhotosUI
    import SwiftUI

    /// A screen that exists only in test builds. It shows what Apple's detection finds in a
    /// chosen photo, with the older and the newer face request side by side, so the owner can
    /// judge whether the points sit exactly on the lips and eyes.
    struct FindingsTestScreen: View {
        @State private var chosenPhoto: PhotosPickerItem?
        @State private var result: FindingsTestResult?
        @State private var isTesting = false
        @State private var testFailed = false
        @State private var showsPersonMask = true

        var body: some View {
            ScrollView {
                VStack(spacing: 16) {
                    PhotosPicker(
                        selection: $chosenPhoto,
                        matching: .images,
                        preferredItemEncoding: .current
                    ) {
                        Text("Choose a photo to test", bundle: .module)
                            .frame(minHeight: 44)
                            .foregroundStyle(.background)
                    }
                    .buttonStyle(.borderedProminent)
                    status
                    if let result {
                        Toggle(isOn: $showsPersonMask) {
                            Text("Show the person mask", bundle: .module)
                        }
                        FindingsComparison(result: result, showsPersonMask: showsPersonMask)
                        ExportFindingsLink(recording: result.recording)
                    }
                }
                .padding()
            }
            .navigationTitle(Text("Face detection test", bundle: .module))
            .task(id: chosenPhoto) { await test(chosenPhoto) }
        }

        @ViewBuilder private var status: some View {
            if isTesting {
                ProgressView { Text("Looking for faces", bundle: .module) }
            } else if testFailed {
                Text("This photo couldn't be tested. Try another one.", bundle: .module)
            }
        }

        private func test(_ item: PhotosPickerItem?) async {
            guard let item else { return }
            isTesting = true
            testFailed = false
            defer { isTesting = false }
            do {
                guard let photo = try await item.loadTransferable(type: Data.self) else {
                    throw UnreadablePhoto()
                }
                result = try await FindingsTestResult.make(from: photo)
            } catch {
                result = nil
                testFailed = true
            }
        }
    }
#endif
