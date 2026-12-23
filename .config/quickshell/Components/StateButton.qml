import Quickshell
import QtQuick
import QtQuick.Layouts

import "../Assets/"

import "."

Rectangle {
    id: root

    required property string title
    required property string icon
    property bool isActive: false
    property bool expansion: true
    property string details: ""
    property bool isExpanded: false
    // Shows the loading shape instead of the icon
    property bool busy: false

    signal clicked
    signal arrowClicked

    Layout.fillWidth: true
    Layout.fillHeight: true
    radius: colors.radiusSmall
    height: 60

    border.color: isActive ? colors.accentOutline : colors.border
    color: isActive ? colors.accentContainer : colors.contrast
    border.width: isActive ? 2 : 1

    // Hover and Click animations
    Behavior on color {
        ColorAnimation {
            duration: 150
        }
    }
    Behavior on border.color {
        ColorAnimation {
            duration: 150
        }
    }

    scale: (mainMouse.pressed || arrowMouse.pressed) ? 0.98 : 1.0
    Behavior on scale {
        NumberAnimation {
            duration: 100
        }
    }

    Rectangle {
        id: hoverOverlay
        anchors.fill: parent
        color: "white"
        opacity: (mainMouse.containsMouse || arrowMouse.containsMouse) ? 0.05 : 0
        radius: root.radius
        Behavior on opacity {
            NumberAnimation {
                duration: 150
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 8
                spacing: 12

                Item {
                    implicitWidth: 24
                    implicitHeight: 24

                    CImage {
                        anchors.fill: parent
                        iconSource: root.icon
                        visible: !root.busy
                    }

                    LoadingShape {
                        anchors.fill: parent
                        color: colors.accent
                        visible: root.busy
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0

                    Text {
                        text: root.title
                        color: colors.fg
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        font {
                            family: colors.fontFamily
                            pixelSize: 18
                            bold: true
                        }
                    }

                    Text {
                        text: root.details
                        color: Qt.rgba(colors.fg.r, colors.fg.g, colors.fg.b, 0.6)
                        visible: root.details !== ""
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        font {
                            family: colors.fontFamily
                            pixelSize: 13
                        }
                    }
                }
            }

            MouseArea {
                id: mainMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.clicked();
                }
            }
        }

        Rectangle {
            Layout.preferredWidth: 2
            Layout.fillHeight: true
            Layout.topMargin: 0
            Layout.bottomMargin: 0
            visible: root.expansion
            color: root.isActive ? colors.accentOutline : colors.border
        }

        Item {
            id: arrowItem
            Layout.preferredWidth: 50
            Layout.fillHeight: true
            visible: root.expansion

            CImage {
                id: chevronImage
                anchors.centerIn: parent
                width: 32
                height: 32
                iconSource: Icons.chevronRight
                rotation: root.isExpanded ? 90 : 0
                Behavior on rotation {
                    NumberAnimation {
                        duration: 150
                        easing.type: Easing.InOutQuad
                    }
                }
            }

            MouseArea {
                id: arrowMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.arrowClicked();
                }
            }
        }
    }
}
