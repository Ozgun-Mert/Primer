import CoreGraphics
import Foundation
import Vision

/// Runs every Vision request that Primer plans to use on a computer-made picture, and prints a
/// table of which ones work on this Mac.
///
/// CI shows the table, because some requests need hardware that GitHub's Macs may not have.
/// It is a separate program, so the app never contains it.
@main
@MainActor  // so each check runs where it was written, without crossing to another thread
struct VisionCheck {
    static func main() async {
        guard let picture = testPicture() else {
            print("The test picture could not be made.")
            return
        }
        let olderFaces = await row("VNDetectFaceLandmarksRequest (older)") {
            try VNImageRequestHandler(cgImage: picture).perform([VNDetectFaceLandmarksRequest()])
        }
        let newerFaces = await row("DetectFaceLandmarksRequest (newer)") {
            _ = try await DetectFaceLandmarksRequest().perform(on: picture)
        }
        let bodies = await row("DetectHumanRectanglesRequest") {
            _ = try await DetectHumanRectanglesRequest().perform(on: picture)
        }
        let personMasks = await row("GeneratePersonInstanceMaskRequest") {
            _ = try await GeneratePersonInstanceMaskRequest().perform(on: picture)
        }
        let personMask = await row("GeneratePersonSegmentationRequest") {
            _ = try await GeneratePersonSegmentationRequest().perform(on: picture)
        }
        let objectMasks = await row("GenerateForegroundInstanceMaskRequest") {
            _ = try await GenerateForegroundInstanceMaskRequest().perform(on: picture)
        }
        let horizon = await row("DetectHorizonRequest") {
            _ = try await DetectHorizonRequest().perform(on: picture)
        }
        let rows = [
            "| Request | Works on this Mac |", "|---|---|",
            olderFaces, newerFaces, bodies, personMasks, personMask, objectMasks, horizon,
        ]
        print(rows.joined(separator: "\n"))
    }

    /// One line of the table: the request's name, and yes or the error it gave.
    private static func row(_ name: String, _ request: () async throws -> Void) async -> String {
        do {
            try await request()
            return "| \(name) | yes |"
        } catch {
            let reason = error.localizedDescription.replacingOccurrences(of: "|", with: "/")
            return "| \(name) | no: \(reason) |"
        }
    }

    /// A grey square with a lighter circle. It shows no person, which is fine: the check is
    /// whether a request runs at all, not what it finds.
    private static func testPicture() -> CGImage? {
        let size = 256
        guard let colours = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let context = CGContext(
            data: nil,
            width: size,
            height: size,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colours,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        )
        context?.setFillColor(gray: 0.3, alpha: 1)
        context?.fill(CGRect(x: 0, y: 0, width: size, height: size))
        context?.setFillColor(gray: 0.8, alpha: 1)
        context?.fillEllipse(in: CGRect(x: 64, y: 64, width: 128, height: 128))
        return context?.makeImage()
    }
}
