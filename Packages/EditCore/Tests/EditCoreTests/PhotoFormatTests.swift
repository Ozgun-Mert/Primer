import EditCore
import Testing

@Test(arguments: PhotoFormat.allCases)
func formatIsFoundAgainFromItsOwnTypeName(format: PhotoFormat) {
    #expect(PhotoFormat(typeIdentifier: format.typeIdentifier) == format)
}

@Test func heifCountsAsHEIC() {
    #expect(PhotoFormat(typeIdentifier: "public.heif") == .heic)
}

@Test func otherFileTypesAreNotOpened() {
    for typeName in ["com.compuserve.gif", "public.tiff", "com.adobe.raw-image", "", "jpeg"] {
        #expect(PhotoFormat(typeIdentifier: typeName) == nil)
    }
}

@Test func fileNamesGetTheUsualEnding() {
    #expect(PhotoFormat.heic.fileExtension == "heic")
    #expect(PhotoFormat.jpeg.fileExtension == "jpg")
    #expect(PhotoFormat.png.fileExtension == "png")
}
