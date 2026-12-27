pragma ComponentBehavior: Bound

import QtQuick

// One dot per sensor in use. Takes no space when nothing is.
Row {
    id: root

    required property var sensors
    property int dotSize: 8
    property int gap: 5

    Repeater {
        model: root.sensors

        delegate: Item {
            id: slot
            required property var modelData

            width: modelData.active ? root.dotSize + root.gap : 0
            height: root.dotSize
            visible: width > 0
            Behavior on width {
                NumberAnimation {
                    duration: 200
                    easing.type: Easing.OutCubic
                }
            }

            Rectangle {
                anchors.centerIn: parent
                width: root.dotSize
                height: root.dotSize
                radius: width / 2
                color: slot.modelData.tint
                // Keeps the dot readable on any wallpaper or video
                border.width: 1
                border.color: "#40000000"
                scale: slot.width / (root.dotSize + root.gap)
            }
        }
    }
}
