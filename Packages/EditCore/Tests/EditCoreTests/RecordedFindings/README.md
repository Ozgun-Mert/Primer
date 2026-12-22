# Recorded findings

Each JSON file here is what Apple's face detection found in one photo, recorded with the face detection test in a test build of Primer. A file holds positions only, never the photo.

`made-up-face.json` is invented by hand. The others come from the owner's phone.

To add one, choose a photo on the face detection test screen, tap **Export positions**, give the file a name that says what the photo shows, such as `glasses.json` or `group-of-three.json`, and put it into this folder. Every test that reads recordings picks it up by itself.
