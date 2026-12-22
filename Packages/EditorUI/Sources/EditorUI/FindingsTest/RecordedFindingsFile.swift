#if DEBUG
    import CoreTransferable
    import EditCore
    import Foundation
    import UniformTypeIdentifiers

    /// A recording of findings as a JSON file, so it can be shared from the phone.
    ///
    /// The file holds positions only, never the photo, so it may go into the repository.
    struct RecordedFindingsFile: Transferable {
        let recording: RecordedFindings

        static var transferRepresentation: some TransferRepresentation {
            DataRepresentation(exportedContentType: .json) { file in
                try file.json()
            }
            .suggestedFileName("findings.json")
        }

        /// The recording as JSON with sorted keys, so two recordings are easy to compare.
        func json() throws -> Data {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            return try encoder.encode(recording)
        }
    }
#endif
