import QtQuick

// Material 3 switch. Purely visual: the row around it handles the click.
Rectangle {
    id: root

    required property var colors
    property bool checked: false

    implicitWidth: 36
    implicitHeight: 20
    radius: height / 2
    color: checked ? colors.accent : "transparent"
    border.width: 2
    border.color: checked ? colors.accent : colors.border

    Behavior on color {
        ColorAnimation {
            duration: 150
        }
    }

    Rectangle {
        property int size: root.checked ? 14 : 8
        width: size
        height: size
        radius: size / 2
        anchors.verticalCenter: parent.verticalCenter
        x: root.checked ? root.width - width - 3 : 6
        color: root.checked ? root.colors.contrast : root.colors.border

        Behavior on x {
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutBack
            }
        }
        Behavior on size {
            NumberAnimation {
                duration: 150
            }
        }
    }
}
