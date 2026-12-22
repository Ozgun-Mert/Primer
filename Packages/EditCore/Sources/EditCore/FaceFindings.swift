/// One face that Apple's face detection found, with its box and the points along each part.
///
/// The parts are the ones Apple's Vision framework names. Each list of points is empty when
/// Vision didn't find that part.
public struct FaceFindings: Codable, Equatable, Sendable {
    /// The rectangle around the face.
    public var box: Area

    /// The outline of the cheeks and the chin, from one ear to the other.
    public var faceContour: [Position] = []

    /// The outline of the eye that Vision calls the left one.
    public var leftEye: [Position] = []

    /// The outline of the eye that Vision calls the right one.
    public var rightEye: [Position] = []

    /// The eyebrow that Vision calls the left one.
    public var leftEyebrow: [Position] = []

    /// The eyebrow that Vision calls the right one.
    public var rightEyebrow: [Position] = []

    /// The outline of the nose.
    public var nose: [Position] = []

    /// The ridge of the nose, from between the eyes to its tip.
    public var noseCrest: [Position] = []

    /// The line down the middle of the face.
    public var medianLine: [Position] = []

    /// The outer edge of the lips.
    public var outerLips: [Position] = []

    /// The inner edge of the lips, around the opening of the mouth.
    public var innerLips: [Position] = []

    /// The pupil that Vision calls the left one.
    public var leftPupil: [Position] = []

    /// The pupil that Vision calls the right one.
    public var rightPupil: [Position] = []

    /// Creates a face with its box and no points yet.
    public init(box: Area) {
        self.box = box
    }
}
