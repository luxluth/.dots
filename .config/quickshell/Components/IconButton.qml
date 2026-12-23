import QtQuick
import "../Core"

// Borderless square button: just an icon, with a hover tint and press feedback.
Rectangle {
    id: root

    required property Colors colors
    required property string icon
    property int iconSize: 16
    property real iconRotation: 0
    property color coloring: colors.fg

    signal clicked

    implicitWidth: 24
    implicitHeight: 24
    radius: colors.radiusSmall
    color: mouse.containsMouse ? Qt.alpha(colors.fg, 0.1) : "transparent"

    scale: mouse.pressed ? 0.9 : 1.0
    Behavior on scale {
        NumberAnimation {
            duration: 100
        }
    }

    CImage {
        anchors.centerIn: parent
        width: root.iconSize
        height: root.iconSize
        iconSource: root.icon
        coloring: root.coloring
        rotation: root.iconRotation

        Behavior on rotation {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
