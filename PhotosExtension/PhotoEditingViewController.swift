import EditCore
import EditorUI
import Photos
import PhotosUI
import SwiftUI
import UIKit

/// Primer under Edit in Apple's Photos app, with the same editor as the app. Photos keeps the
/// original and Primer's recipe next to the photo, so Revert always works and the edit can be
/// continued later.
final class PhotoEditingViewController: UIViewController, @preconcurrency PHContentEditingController
{
    private var input: PHContentEditingInput?
    /// Named apart from UIKit's own `editing`, which every view controller has.
    private var photoEdit: PhotosEditing?

    func canHandle(_ adjustmentData: PHAdjustmentData) -> Bool {
        PhotosAdjustment.canContinue(
            formatIdentifier: adjustmentData.formatIdentifier,
            formatVersion: adjustmentData.formatVersion)
    }

    func startContentEditing(
        with contentEditingInput: PHContentEditingInput, placeholderImage: UIImage
    ) {
        input = contentEditingInput
        guard let url = contentEditingInput.fullSizeImageURL,
            let data = try? Data(contentsOf: url)
        else { return }
        let earlier = contentEditingInput.adjustmentData.flatMap { stored in
            canHandle(stored) ? PhotosAdjustment.recipe(from: stored.data) : nil
        }
        guard let editing = PhotosEditing(photo: data, continuing: earlier) else { return }
        self.photoEdit = editing
        let screen = UIHostingController(rootView: editing.screen)
        addChild(screen)
        screen.view.frame = view.bounds
        screen.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(screen.view)
        screen.didMove(toParent: self)
    }

    func finishContentEditing(completionHandler: @escaping (PHContentEditingOutput?) -> Void) {
        guard let input, let editing = photoEdit else {
            completionHandler(nil)
            return
        }
        Task {
            let output = PHContentEditingOutput(contentEditingInput: input)
            do {
                let type = output.defaultRenderedContentType ?? .jpeg
                let file = try await editing.finishedFile(typeIdentifier: type.identifier)
                try file.write(to: output.renderedContentURL(for: type))
                output.adjustmentData = PHAdjustmentData(
                    formatIdentifier: PhotosAdjustment.formatIdentifier,
                    formatVersion: PhotosAdjustment.formatVersion,
                    data: try PhotosAdjustment.data(of: editing.recipe))
                completionHandler(output)
            } catch {
                completionHandler(nil)
            }
        }
    }

    var shouldShowCancelConfirmation: Bool {
        photoEdit?.hasChanges ?? false
    }

    func cancelContentEditing() {
        photoEdit = nil
    }
}
