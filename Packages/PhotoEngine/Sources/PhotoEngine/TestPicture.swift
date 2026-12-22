#if DEBUG
    import CoreGraphics
    import Foundation
    import ImageIO

    /// A computer-made photo for test builds, so UI tests can open the editor without a photo
    /// of a real person and without Apple's photo picker.
    public enum TestPicture {
        /// A JPEG with soft colour bands, as large as a small camera photo.
        public static func jpeg() -> Data? {
            let width = 1_200
            let height = 900
            guard let colours = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
            let context = CGContext(
                data: nil,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: colours,
                bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
            )
            let bands = [[0.95, 0.75, 0.55], [0.55, 0.75, 0.85], [0.35, 0.55, 0.45]]
            for (index, band) in bands.enumerated() {
                context?.setFillColor(red: band[0], green: band[1], blue: band[2], alpha: 1)
                let top = height * index / bands.count
                context?.fill(CGRect(x: 0, y: top, width: width, height: height / bands.count))
            }
            guard let picture = context?.makeImage() else { return nil }
            let file = NSMutableData()
            let jpeg = "public.jpeg" as CFString
            let destination = CGImageDestinationCreateWithData(file as CFMutableData, jpeg, 1, nil)
            guard let destination else { return nil }
            CGImageDestinationAddImage(destination, picture, nil)
            guard CGImageDestinationFinalize(destination) else { return nil }
            return file as Data
        }
    }
#endif
