import QtQuick
import QtQuick.Layouts

// Material 3 slider: thick track split around a slim handle, with a stop dot at the end.
Item {
    id: root

    required property var colors

    // Only ever read here, so the caller's binding survives dragging
    property real value: 0
    property real dragValue: 0
    readonly property alias pressed: pointer.pressed
    readonly property real displayValue: Math.max(0, Math.min(1, pressed ? dragValue : value))

    signal changeRequested(real newValue)

    readonly property int handleSpace: 4
    readonly property int gap: 5
    readonly property real handleX: (width - handleSpace) * displayValue

    Layout.fillWidth: true
    implicitHeight: 34

    // Up to the handle
    Rectangle {
        width: Math.max(0, root.handleX - root.gap)
        height: parent.height
        visible: width > 0
        color: root.colors.accent
        topLeftRadius: Math.min(root.colors.radiusBase, width / 2)
        bottomLeftRadius: topLeftRadius
        topRightRadius: Math.min(root.colors.radiusExtraSmall, width / 2)
        bottomRightRadius: topRightRadius
    }

    // Past the handle
    Rectangle {
        x: root.handleX + root.handleSpace + root.gap
        width: Math.max(0, root.width - x)
        height: parent.height
        visible: width > 0
        color: root.colors.md3.secondary_container
        topLeftRadius: Math.min(root.colors.radiusExtraSmall, width / 2)
        bottomLeftRadius: topLeftRadius
        topRightRadius: Math.min(root.colors.radiusBase, width / 2)
        bottomRightRadius: topRightRadius

        Rectangle {
            visible: parent.width > 20
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: 8
            width: 4
            height: 4
            radius: 2
            color: root.colors.accent
        }
    }

    // Handle: gets slimmer while held
    Rectangle {
        x: root.handleX + (root.handleSpace - width) / 2
        anchors.verticalCenter: parent.verticalCenter
        width: root.pressed ? 2 : root.handleSpace
        height: parent.height + 10
        radius: width / 2
        color: root.colors.accent

        Behavior on width {
            NumberAnimation {
                duration: 100
            }
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor

        function updateDrag(mouseX) {
            root.dragValue = Math.max(0, Math.min(1, (mouseX - root.handleSpace / 2) / (width - root.handleSpace)));
            root.changeRequested(root.dragValue);
        }

        onPressed: mouse => updateDrag(mouse.x)
        onPositionChanged: mouse => {
            if (pressed)
                updateDrag(mouse.x);
        }
    }
}
