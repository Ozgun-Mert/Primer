import EditCore
import Foundation

/// Finds faces and people in a photo.
///
/// This is a protocol only so that tests of screens and drawing can use recorded findings,
/// because some of Apple's requests don't run in the simulator.
public protocol PeopleFinder: Sendable {
    /// What the finder sees in the photo file, with positions on the upright photo.
    func findings(in photo: Data) async throws -> PhotoFindings
}
