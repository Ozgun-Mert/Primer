/// Everything Apple's detection found in one photo: faces and the bodies of people.
public struct PhotoFindings: Codable, Equatable, Sendable {
    /// The faces, each with its box and points.
    public var faces: [FaceFindings]

    /// The rectangles around the people's whole bodies.
    public var bodies: [Area]

    /// Creates findings from the faces and bodies that were found.
    public init(faces: [FaceFindings] = [], bodies: [Area] = []) {
        self.faces = faces
        self.bodies = bodies
    }
}
