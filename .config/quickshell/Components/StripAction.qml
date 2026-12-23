import QtQuick

// One cell of an outlined strip: icon with its name underneath.
Item {
    id: root

    required property var colors
    required property string icon
    required property string label
    property bool danger: false
    property bool divider: false

    readonly property color foreground: danger ? colors.red : colors.fg

    signal clicked

    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: root.colors.radiusSmall
        color: root.foreground
        opacity: pointer.pressed ? 0.14 : (pointer.containsMouse ? 0.07 : 0)
    }

    Rectangle {
        width: 1
        height: parent.height
        color: root.colors.border
        visible: root.divider
    }

    Column {
        anchors.centerIn: parent
        spacing: 8

        CImage {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 22
            height: 22
            iconSource: root.icon
            coloring: root.foreground
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.label
            color: root.danger ? root.colors.red : Qt.alpha(root.colors.fg, 0.7)
            font.family: root.colors.fontFamily
            font.pixelSize: 12
            font.capitalization: Font.AllUppercase
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
