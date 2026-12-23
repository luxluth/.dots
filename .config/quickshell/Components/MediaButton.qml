import QtQuick
import QtQuick.Layouts

// Material 3 expressive button: its corners morph between a pill and a rounded square,
// and tighten further while pressed.
Rectangle {
    id: root

    required property color accent
    required property color onAccent
    required property color foreground
    required property string icon
    property bool filled: false
    property bool squared: false
    property bool available: true
    property int iconSize: 20
    property real iconRotation: 0
    readonly property alias pressed: pointer.pressed

    signal activated

    implicitHeight: 52
    Layout.preferredHeight: implicitHeight

    radius: pressed ? 10 : (squared ? 16 : height / 2)
    color: filled ? accent : Qt.alpha(accent, 0.18)
    opacity: available ? 1 : 0.4

    Behavior on radius {
        NumberAnimation {
            duration: 260
            easing.type: Easing.OutBack
            easing.overshoot: 1.4
        }
    }

    // Hover / press tint
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.filled ? root.onAccent : root.accent
        opacity: pointer.pressed ? 0.16 : (pointer.containsMouse ? 0.08 : 0)
        Behavior on opacity {
            NumberAnimation {
                duration: 120
            }
        }
    }

    CImage {
        anchors.centerIn: parent
        width: root.iconSize
        height: root.iconSize
        iconSource: root.icon
        rotation: root.iconRotation
        coloring: root.filled ? root.onAccent : root.foreground
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        enabled: root.available
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }
}
