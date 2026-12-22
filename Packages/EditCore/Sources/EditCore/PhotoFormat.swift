/// The kinds of photo file Primer opens. A saved photo keeps the kind of its original.
public enum PhotoFormat: String, CaseIterable, Codable, Sendable {
    case heic
    case jpeg
    case png

    /// Finds the format from Apple's name for a file type, such as "public.jpeg".
    /// Returns nil for every other kind of file.
    public init?(typeIdentifier: String) {
        switch typeIdentifier {
        // Some apps call HEIC by its family's name, HEIF.
        case "public.heic", "public.heif":
            self = .heic
        case "public.jpeg":
            self = .jpeg
        case "public.png":
            self = .png
        default:
            return nil
        }
    }

    /// Apple's name for the file type, used when the file is written.
    public var typeIdentifier: String {
        switch self {
        case .heic:
            "public.heic"
        case .jpeg:
            "public.jpeg"
        case .png:
            "public.png"
        }
    }

    /// The usual ending of the file name.
    public var fileExtension: String {
        switch self {
        case .heic:
            "heic"
        case .jpeg:
            "jpg"
        case .png:
            "png"
        }
    }
}
