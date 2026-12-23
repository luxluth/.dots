import QtQuick
import QtQuick.Layouts

// Compact on/off tile, styled like StateButton.
Rectangle {
    id: root

    required property var colors
    required property string icon
    required property string label
    property bool checked: false

    signal clicked

    radius: colors.radiusSmall
    color: checked ? colors.accentContainer : colors.contrast
    border.color: checked ? colors.accentOutline : colors.border
    border.width: checked ? 2 : 1
    scale: pointer.pressed ? 0.98 : 1

    Behavior on color {
        ColorAnimation {
            duration: 150
        }
    }
    Behavior on scale {
        NumberAnimation {
            duration: 100
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: root.colors.fg
        opacity: pointer.containsMouse ? 0.05 : 0
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 6
        spacing: 10

        CImage {
            Layout.preferredWidth: 22
            Layout.preferredHeight: 22
            iconSource: root.icon
            coloring: root.colors.fg
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                Layout.fillWidth: true
                text: root.label
                color: root.colors.fg
                elide: Text.ElideRight
                font.family: root.colors.fontFamily
                font.pixelSize: 15
                font.bold: true
            }

            Text {
                text: root.checked ? "On" : "Off"
                color: Qt.alpha(root.colors.fg, 0.6)
                font.family: root.colors.fontFamily
                font.pixelSize: 13
                font.capitalization: Font.AllUppercase
            }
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
