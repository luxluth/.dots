import QtQuick

// One wallpaper, drawn the same way by the fading window and by the lock screen itself, so
// going from one to the other is invisible.
Item {
    id: root

    // { path, fill } from shell.qml
    property var picture
    // Waits for the image, instead of appearing without it for a moment
    property bool blocking: false
    readonly property bool ready: image.status !== Image.Loading

    Rectangle {
        anchors.fill: parent
        color: root.picture?.fill ?? "#14140f"
    }

    Image {
        id: image
        anchors.fill: parent
        source: root.picture?.path ? "file://" + encodeURI(root.picture.path) : ""
        sourceSize.width: 1920
        fillMode: Image.PreserveAspectCrop
        asynchronous: !root.blocking
    }
}
