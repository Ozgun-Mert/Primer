#if DEBUG
    import CoreGraphics
    import EditCore
    import Foundation
    import ImageIO

    extension TestPicture {
        /// A computer-made face for test builds, drawn where the invented findings of
        /// `made-up-face.json` put its parts, so that UI tests can try makeup without a photo
        /// of a real person and without Vision, which doesn't find faces in the simulator.
        public static func faceJPEG() -> Data? {
            let (width, height) = (900, 1_200)
            guard let colours = CGColorSpace(name: CGColorSpace.sRGB),
                let context = CGContext(
                    data: nil, width: width, height: height, bitsPerComponent: 8,
                    bytesPerRow: 0, space: colours,
                    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
            else { return nil }
            // Core Graphics counts from the bottom left, the findings from the top left.
            context.translateBy(x: 0, y: CGFloat(height))
            context.scaleBy(x: CGFloat(width), y: -CGFloat(height))
            drawFace(in: context)
            guard let picture = context.makeImage() else { return nil }
            let file = NSMutableData()
            let jpeg = "public.jpeg" as CFString
            let destination = CGImageDestinationCreateWithData(file as CFMutableData, jpeg, 1, nil)
            guard let destination else { return nil }
            CGImageDestinationAddImage(destination, picture, nil)
            guard CGImageDestinationFinalize(destination) else { return nil }
            return file as Data
        }

        /// What Vision would find in front of `faceJPEG()`: the head and shoulders, white on
        /// black, at a quarter of the photo's size, as Vision's masks are smaller than photos.
        public static func madeUpForeground() -> CGImage? {
            let (width, height) = (225, 300)
            guard
                let context = CGContext(
                    data: nil, width: width, height: height, bitsPerComponent: 8,
                    bytesPerRow: 0, space: CGColorSpaceCreateDeviceGray(),
                    bitmapInfo: CGImageAlphaInfo.none.rawValue)
            else { return nil }
            context.translateBy(x: 0, y: CGFloat(height))
            context.scaleBy(x: CGFloat(width), y: -CGFloat(height))
            context.setFillColor(gray: 1, alpha: 1)
            let face = madeUpFace.box
            context.fillEllipse(
                in: CGRect(
                    x: face.x, y: face.y - 0.04, width: face.width, height: face.height + 0.04))
            context.fillEllipse(in: CGRect(x: 0.2, y: 0.6, width: 0.6, height: 0.8))
            return context.makeImage()
        }

        /// Draws the face on a context that measures in shares of the picture, from the top left.
        private static func drawFace(in context: CGContext) {
            let face = madeUpFace
            // The skin is shade 6 of the Monk Skin Tone Scale by Ellis Monk, skintone.google,
            // used under CC BY 4.0.
            context.setFillColor(red: 0.43, green: 0.36, blue: 0.33, alpha: 1)
            context.fill(CGRect(x: 0, y: 0, width: 1, height: 1))
            context.setFillColor(red: 0xA0 / 255, green: 0x7E / 255, blue: 0x56 / 255, alpha: 1)
            fill(
                face.faceContour + [Position(x: 0.64, y: 0.3), Position(x: 0.36, y: 0.3)], context)
            context.fillEllipse(in: CGRect(x: 0.36, y: 0.24, width: 0.28, height: 0.2))
            context.setFillColor(red: 0.58, green: 0.33, blue: 0.3, alpha: 1)
            fill(face.outerLips, context)
            context.setFillColor(red: 0.93, green: 0.92, blue: 0.88, alpha: 1)
            fill(face.innerLips, context)
            context.setFillColor(red: 0.95, green: 0.95, blue: 0.93, alpha: 1)
            fill(face.leftEye, context)
            fill(face.rightEye, context)
            context.setFillColor(red: 0.2, green: 0.14, blue: 0.1, alpha: 1)
            for pupil in face.leftPupil + face.rightPupil {
                context.fillEllipse(
                    in: CGRect(x: pupil.x - 0.008, y: pupil.y - 0.008, width: 0.016, height: 0.016))
            }
            context.setStrokeColor(red: 0.2, green: 0.14, blue: 0.1, alpha: 1)
            context.setLineWidth(0.01)
            for brow in [face.leftEyebrow, face.rightEyebrow] {
                context.addLines(between: brow.map { CGPoint(x: $0.x, y: $0.y) })
                context.strokePath()
            }
        }

        private static func fill(_ points: [Position], _ context: CGContext) {
            context.addLines(between: points.map { CGPoint(x: $0.x, y: $0.y) })
            context.closePath()
            context.fillPath()
        }

        /// What Vision would find in `faceJPEG()`: the invented face of `made-up-face.json`.
        public static var madeUpFace: FaceFindings {
            var face = FaceFindings(box: Area(x: 0.35, y: 0.25, width: 0.3, height: 0.4))
            face.faceContour = points([
                (0.36, 0.42), (0.3627, 0.459), (0.3707, 0.4965), (0.3836, 0.5311), (0.401, 0.5614),
                (0.4222, 0.5863), (0.4464, 0.6048), (0.4727, 0.6162), (0.5, 0.62), (0.5273, 0.6162),
                (0.5536, 0.6048), (0.5778, 0.5863), (0.599, 0.5614), (0.6164, 0.5311),
                (0.6293, 0.4965),
                (0.6373, 0.459), (0.64, 0.42),
            ])
            face.leftEye = points([
                (0.47, 0.38), (0.4612, 0.3885), (0.44, 0.392), (0.4188, 0.3885), (0.41, 0.38),
                (0.4188, 0.3715), (0.44, 0.368), (0.4612, 0.3715),
            ])
            face.rightEye = points([
                (0.59, 0.38), (0.5812, 0.3885), (0.56, 0.392), (0.5388, 0.3885), (0.53, 0.38),
                (0.5388, 0.3715), (0.56, 0.368), (0.5812, 0.3715),
            ])
            face.leftEyebrow = points([
                (0.4, 0.345), (0.416, 0.344), (0.432, 0.343), (0.448, 0.342), (0.464, 0.341),
                (0.48, 0.34),
            ])
            face.rightEyebrow = points([
                (0.52, 0.34), (0.536, 0.341), (0.552, 0.342), (0.568, 0.343), (0.584, 0.344),
                (0.6, 0.345),
            ])
            addMiddleAndMouth(to: &face)
            return face
        }

        private static func addMiddleAndMouth(to face: inout FaceFindings) {
            face.nose = points([
                (0.47, 0.47), (0.4786, 0.47), (0.4871, 0.47), (0.4957, 0.47), (0.5043, 0.47),
                (0.5129, 0.47), (0.5214, 0.47), (0.53, 0.47),
            ])
            face.noseCrest = points([
                (0.5, 0.38), (0.5, 0.396), (0.5, 0.412), (0.5, 0.428), (0.5, 0.444), (0.5, 0.46),
            ])
            face.medianLine = points([
                (0.5, 0.3), (0.5, 0.3356), (0.5, 0.3711), (0.5, 0.4067), (0.5, 0.4422),
                (0.5, 0.4778),
                (0.5, 0.5133), (0.5, 0.5489), (0.5, 0.5844), (0.5, 0.62),
            ])
            face.outerLips = points([
                (0.56, 0.55), (0.5541, 0.5608), (0.5374, 0.5695), (0.5134, 0.5744),
                (0.4866, 0.5744),
                (0.4626, 0.5695), (0.4459, 0.5608), (0.44, 0.55), (0.4459, 0.5392),
                (0.4626, 0.5305),
                (0.4866, 0.5256), (0.5134, 0.5256), (0.5374, 0.5305), (0.5541, 0.5392),
            ])
            face.innerLips = points([
                (0.54, 0.55), (0.52, 0.5569), (0.48, 0.5569), (0.46, 0.55), (0.48, 0.5431),
                (0.52, 0.5431),
            ])
            face.leftPupil = points([(0.44, 0.38)])
            face.rightPupil = points([(0.56, 0.38)])
        }

        private static func points(_ pairs: [(Double, Double)]) -> [Position] {
            pairs.map { Position(x: $0.0, y: $0.1) }
        }
    }
#endif
