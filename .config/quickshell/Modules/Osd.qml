pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../Components"
import "../Core"

// The single bottom-left OSD window. Two layouts:
//  - "message": icon + title + subtitle   (context.osd)
//  - "level":   icon + progress bar + label (context.osdLevel, used by volume/brightness)
Item {
    id: root

    required property Colors colors
    required property Context context

    property string mode: "message"
    property string kind: ""

    property string icon: ""
    property string title: ""
    property string subtitle: ""

    property real value: 0
    property string label: ""
    property int levelAnimMs: 50

    property bool shouldShowOsd: false
    property bool closing: false

    function present(timeout) {
        root.shouldShowOsd = true;
        root.closing = false;
        hideTimer.interval = timeout;
        hideTimer.restart();
    }

    function show(icon, title, subtitle) {
        root.mode = "message";
        root.kind = "";
        root.icon = icon;
        root.title = title;
        root.subtitle = subtitle;
        present(1500);
    }

    function showLevel(kind, icon, value, label) {
        root.mode = "level";
        root.kind = kind;
        root.levelAnimMs = kind === "brightness" ? 150 : 50;
        root.icon = icon;
        root.value = value;
        root.label = label;
        present(1000);
    }

    Timer {
        id: hideTimer
        interval: 1500
        onTriggered: root.closing = true
    }

    LazyLoader {
        active: root.shouldShowOsd && root.colors !== null

        PanelWindow {
            anchors {
                bottom: true
                left: true
            }

            screen: root.context.focusedScreen

            margins.bottom: 20
            margins.left: 20

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "qs-osd"
            WlrLayershell.exclusiveZone: -1

            implicitWidth: 236
            implicitHeight: 70
            color: "transparent"

            // An empty click mask prevents the window from blocking mouse events.
            mask: Region {}

            Item {
                id: container
                anchors.centerIn: parent
                width: 216
                height: 50

                opacity: 0
                scale: 0.9
                transformOrigin: Item.Center

                ParallelAnimation {
                    id: enterAnim
                    running: true
                    NumberAnimation {
                        target: container
                        property: "scale"
                        from: 0.9
                        to: 1.0
                        duration: 200
                        easing.type: Easing.OutBack
                    }
                    NumberAnimation {
                        target: container
                        property: "opacity"
                        from: 0
                        to: 1
                        duration: 150
                    }
                }

                ParallelAnimation {
                    id: exitAnim
                    onFinished: root.shouldShowOsd = false
                    NumberAnimation {
                        target: container
                        property: "scale"
                        from: 1.0
                        to: 0.9
                        duration: 150
                        easing.type: Easing.InQuad
                    }
                    NumberAnimation {
                        target: container
                        property: "opacity"
                        from: 1
                        to: 0
                        duration: 100
                    }
                }

                Connections {
                    target: root
                    function onClosingChanged() {
                        if (root.closing) {
                            exitAnim.start();
                        } else {
                            exitAnim.stop();
                            enterAnim.start();
                        }
                    }
                }

                Rectangle {
                    id: outer
                    anchors.fill: parent
                    radius: root.colors.radiusOsd
                    color: Qt.rgba(root.colors.bg.r, root.colors.bg.g, root.colors.bg.b, 0.9)
                    border.width: 1
                    border.color: Qt.rgba(root.colors.fg.r, root.colors.fg.g, root.colors.fg.b, 0.1)

                    // Message layout
                    RowLayout {
                        visible: root.mode === "message"
                        anchors {
                            fill: parent
                            leftMargin: 20
                            rightMargin: 20
                        }
                        spacing: 15

                        CImage {
                            iconSource: root.icon
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            Text {
                                Layout.fillWidth: true
                                text: root.title
                                color: root.colors.fg
                                font.bold: true
                                font.pixelSize: 14
                                font.family: root.colors.fontFamily
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                text: root.subtitle
                                color: Qt.lighter(root.colors.fg, 1.5)
                                font.pixelSize: 12
                                font.family: root.colors.fontFamily
                                elide: Text.ElideRight
                                visible: root.subtitle.length > 0
                            }
                        }
                    }

                    // Level layout (volume / brightness)
                    RowLayout {
                        visible: root.mode === "level"
                        anchors {
                            fill: parent
                            leftMargin: 20
                            rightMargin: 20
                        }

                        CImage {
                            iconSource: root.icon
                            coloring: root.colors.fg
                        }

                        ColumnLayout {
                            Layout.fillWidth: true

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignHCenter

                                implicitHeight: 7
                                implicitWidth: 120
                                radius: root.colors.radiusBase
                                color: Qt.rgba(root.colors.fg.r, root.colors.fg.g, root.colors.fg.b, 0.1)
                                border.width: 1
                                border.color: Qt.rgba(root.colors.fg.r, root.colors.fg.g, root.colors.fg.b, 0.1)

                                Rectangle {
                                    anchors {
                                        left: parent.left
                                        top: parent.top
                                        bottom: parent.bottom
                                    }
                                    color: root.colors.fg

                                    implicitWidth: Math.min(parent.width, Math.max(0, parent.width * root.value))
                                    radius: parent.radius

                                    Behavior on implicitWidth {
                                        NumberAnimation {
                                            duration: root.levelAnimMs
                                        }
                                    }
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: root.label
                                color: Qt.lighter(root.colors.fg, 2.1)
                                elide: Text.ElideRight
                                font.family: root.colors.fontFamily
                                font.features: root.colors.fixedDigits
                                font.pixelSize: 13
                            }
                        }
                    }
                }
            }
        }
    }
}
