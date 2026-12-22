/// Everything Apple's detection found in one photo: faces, the bodies of people, and the main
/// object when there is no person.
public struct PhotoFindings: Codable, Equatable, Sendable {
    /// The faces, each with its box and points.
    public var faces: [FaceFindings]

    /// The rectangles around the people's whole bodies.
    public var bodies: [Area]

    /// The rectangle around the most important thing in the photo, or nil if Vision saw none.
    ///
    /// Smart crop centres it when the photo shows no person.
    public var mainObject: Area?

    /// Creates findings from the faces, bodies and main object that were found.
    public init(faces: [FaceFindings] = [], bodies: [Area] = [], mainObject: Area? = nil) {
        self.faces = faces
        self.bodies = bodies
        self.mainObject = mainObject
    }
}
