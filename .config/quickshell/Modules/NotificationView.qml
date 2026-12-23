pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications

import "../Core"
import "../Components"
import "../Assets"

Rectangle {
    id: root

    required property Colors colors
    required property Context context
    // Whether the panel is on screen; stacks fold back up when it closes
    property bool active: true
    signal closed

    // appName -> true for every group the user has unstacked
    property var expandedApps: ({})

    onActiveChanged: {
        if (!active)
            expandedApps = {};
    }

    function toggleGroup(appName) {
        const next = Object.assign({}, expandedApps);
        next[appName] = !next[appName];
        expandedApps = next;
    }

    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.preferredHeight: 400
    Layout.minimumHeight: 300

    radius: colors.radiusBase
    border.color: root.colors.border
    border.width: 2
    color: root.colors.contrast

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 4

            Text {
                Layout.fillWidth: true
                text: "Notifications"
                color: root.colors.fg
                font.family: root.colors.fontFamily
                font.bold: true
                font.pixelSize: 20
            }

            IconButton {
                visible: root.context.nsTracked.count > 0
                implicitWidth: 30
                implicitHeight: 30
                colors: root.colors
                icon: Icons.clean
                iconSize: 20
                onClicked: root.context.notifier.dismissAll()
            }

            IconButton {
                implicitWidth: 30
                implicitHeight: 30
                colors: root.colors
                icon: root.context.dnd ? Icons.bellOff : Icons.bell
                iconSize: 20
                coloring: root.context.dnd ? root.colors.red : root.colors.fg
                onClicked: root.context.dnd = !root.context.dnd
            }
        }

        Text {
            visible: root.context.nsTracked.count === 0
            text: "No notifications"
            color: root.colors.transparentFg
            font.family: root.colors.fontFamily
            font.pixelSize: 14
            Layout.alignment: Qt.AlignHCenter
            Layout.fillHeight: true
            verticalAlignment: Text.AlignVCenter
        }

        ListView {
            id: groupList
            visible: root.context.nsTracked.count > 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 14
            boundsBehavior: Flickable.StopAtBounds
            model: root.context.notifier.groups

            delegate: Item {
                id: group

                required property string appName
                required property string appIcon
                required property var notifications // ListModel of this app's notifications, newest first

                readonly property int count: cards.count
                readonly property bool stackable: count > 1
                readonly property bool expanded: stackable && root.expandedApps[appName] === true
                readonly property bool stacked: stackable && !expanded

                // How far each card behind the front one sticks out, and how much narrower it gets
                readonly property int peek: 7
                readonly property int inset: 10
                readonly property int gap: 8

                property real frontHeight: 0
                property real stackHeight: 0

                width: ListView.view.width
                height: header.height + 8 + stack.height

                function relayout() {
                    const front = cards.itemAt(0);
                    if (!front)
                        return;
                    frontHeight = front.naturalHeight;

                    let y = 0;
                    for (let i = 0; i < cards.count; i++) {
                        const card = cards.itemAt(i);
                        if (!card)
                            continue;
                        if (expanded) {
                            card.y = y;
                            y += card.naturalHeight + gap;
                        } else {
                            card.y = Math.min(i, 2) * peek;
                        }
                    }
                    stackHeight = expanded ? y - gap : frontHeight + Math.min(cards.count - 1, 2) * peek;
                }

                onExpandedChanged: relayout()

                Item {
                    id: header
                    width: parent.width
                    height: 26

                    MouseArea {
                        anchors.fill: parent
                        enabled: group.stackable
                        cursorShape: group.stackable ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: root.toggleGroup(group.appName)
                    }

                    RowLayout {
                        anchors.fill: parent
                        spacing: 8

                        Image {
                            Layout.preferredWidth: 20
                            Layout.preferredHeight: 20
                            source: Quickshell.iconPath(group.appIcon, "application-x-executable")
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                            mipmap: true
                        }

                        Text {
                            Layout.maximumWidth: 320
                            text: group.appName
                            color: root.colors.fg
                            font.family: root.colors.fontFamily
                            font.bold: true
                            font.pixelSize: 14
                            elide: Text.ElideRight
                        }

                        Rectangle {
                            visible: group.stackable
                            implicitWidth: Math.max(20, countText.implicitWidth + 10)
                            implicitHeight: 18
                            radius: root.colors.radiusSmall
                            color: root.colors.accentContainer

                            Text {
                                id: countText
                                anchors.centerIn: parent
                                text: group.count
                                color: root.colors.md3.on_primary_container
                                font.family: root.colors.fontFamily
                                font.bold: true
                                font.pixelSize: 12
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        IconButton {
                            visible: group.stackable
                            colors: root.colors
                            icon: Icons.chevronRight
                            iconSize: 18
                            iconRotation: group.expanded ? 90 : 0
                            onClicked: root.toggleGroup(group.appName)
                        }

                        IconButton {
                            colors: root.colors
                            icon: Icons.clean
                            iconSize: 14
                            onClicked: root.context.notifier.dismissGroup(group.appName)
                        }
                    }
                }

                Item {
                    id: stack
                    anchors.top: header.bottom
                    anchors.topMargin: 8
                    width: parent.width
                    height: group.stackHeight

                    Behavior on height {
                        NumberAnimation {
                            duration: 220
                            easing.type: Easing.OutCubic
                        }
                    }

                    // Catches clicks on the edges peeking out below the front card
                    MouseArea {
                        anchors.fill: parent
                        z: -1000
                        enabled: group.stacked
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.toggleGroup(group.appName)
                    }

                    Repeater {
                        id: cards
                        model: group.notifications
                        onCountChanged: Qt.callLater(group.relayout)

                        delegate: Rectangle {
                            id: card

                            required property int index
                            required property Notification notification

                            readonly property int depth: group.expanded ? 0 : index
                            readonly property bool readable: depth === 0
                            readonly property real naturalHeight: content.implicitHeight + 20
                            readonly property var buttons: root.context.notifier.buttonActions(notification)
                            property bool placed: false

                            onNaturalHeightChanged: Qt.callLater(group.relayout)
                            // Skip the slide-in for the initial position
                            Component.onCompleted: Qt.callLater(() => {
                                if (card)
                                    card.placed = true;
                            })

                            z: -index
                            x: Math.min(depth, 2) * group.inset
                            width: stack.width - 2 * x
                            height: group.expanded ? naturalHeight : group.frontHeight
                            opacity: depth > 2 ? 0 : 1
                            visible: opacity > 0
                            clip: true

                            radius: root.colors.radiusLarge
                            border.width: 2
                            border.color: readable ? root.colors.border : root.colors.muted
                            color: {
                                if (depth === 0)
                                    return root.colors.contrast;
                                const dark = root.colors.isDarkThemed;
                                if (depth === 1)
                                    return root.colors.md3.surface_container_low;
                                return dark ? root.colors.md3.surface : root.colors.md3.surface_container;
                            }

                            Behavior on x {
                                enabled: card.placed
                                NumberAnimation {
                                    duration: 220
                                    easing.type: Easing.OutCubic
                                }
                            }
                            Behavior on y {
                                enabled: card.placed
                                NumberAnimation {
                                    duration: 220
                                    easing.type: Easing.OutCubic
                                }
                            }
                            Behavior on height {
                                enabled: card.placed
                                NumberAnimation {
                                    duration: 220
                                    easing.type: Easing.OutCubic
                                }
                            }
                            Behavior on opacity {
                                enabled: card.placed
                                NumberAnimation {
                                    duration: 160
                                }
                            }

                            scale: cardMouse.pressed ? 0.98 : 1.0
                            Behavior on scale {
                                NumberAnimation {
                                    duration: 100
                                }
                            }

                            MouseArea {
                                id: cardMouse
                                anchors.fill: parent
                                enabled: card.readable
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (group.stacked) {
                                        root.toggleGroup(group.appName);
                                        return;
                                    }
                                    const action = root.context.notifier.defaultAction(card.notification);
                                    if (action) {
                                        action.invoke();
                                        root.closed();
                                    }
                                }
                            }

                            ColumnLayout {
                                id: content
                                anchors {
                                    left: parent.left
                                    right: parent.right
                                    top: parent.top
                                    margins: 10
                                }
                                spacing: 10
                                enabled: card.readable
                                opacity: card.readable ? 1 : 0

                                Behavior on opacity {
                                    NumberAnimation {
                                        duration: 160
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 10

                                    Image {
                                        Layout.preferredWidth: 32
                                        Layout.preferredHeight: 32
                                        Layout.alignment: Qt.AlignTop
                                        source: card.notification?.image || Quickshell.iconPath(card.notification?.appIcon || card.notification?.desktopEntry || card.notification?.appName || "application-x-executable", "application-x-executable")
                                        fillMode: Image.PreserveAspectFit
                                        smooth: true
                                        mipmap: true
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.alignment: Qt.AlignTop
                                        spacing: 2

                                        Text {
                                            Layout.fillWidth: true
                                            text: card.notification?.summary ?? ""
                                            color: root.colors.fg
                                            font.bold: true
                                            font.family: root.colors.fontFamily
                                            font.pixelSize: 14
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            visible: text !== ""
                                            text: card.notification?.body ?? ""
                                            color: root.colors.md3.on_surface_variant
                                            font.family: root.colors.fontFamily
                                            font.pixelSize: 12
                                            elide: Text.ElideRight
                                            wrapMode: Text.WordWrap
                                            maximumLineCount: group.stacked ? 2 : 10
                                        }
                                    }

                                    Text {
                                        text: root.context.timeAgo(root.context.notificationTimes[card.notification?.id])
                                        color: root.colors.md3.on_surface_variant
                                        font.family: root.colors.fontFamily
                                        font.pixelSize: 11
                                        Layout.alignment: Qt.AlignTop
                                        Layout.topMargin: 2
                                    }

                                    IconButton {
                                        Layout.alignment: Qt.AlignTop
                                        Layout.topMargin: -3
                                        Layout.rightMargin: -3
                                        colors: root.colors
                                        icon: Icons.close
                                        iconSize: 16
                                        onClicked: card.notification?.dismiss()
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    visible: card.buttons.length > 0
                                    spacing: 8

                                    Repeater {
                                        model: card.buttons
                                        delegate: Rectangle {
                                            id: actionButton
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: 30
                                            color: actionMouse.containsMouse ? Qt.alpha(root.colors.fg, 0.1) : "transparent"
                                            radius: root.colors.radiusCompact
                                            border.width: 2
                                            border.color: root.colors.border

                                            Behavior on color {
                                                ColorAnimation {
                                                    duration: 150
                                                }
                                            }

                                            Text {
                                                anchors {
                                                    fill: parent
                                                    leftMargin: 8
                                                    rightMargin: 8
                                                }
                                                text: actionButton.modelData.text
                                                color: root.colors.fg
                                                font.family: root.colors.fontFamily
                                                font.pixelSize: 12
                                                horizontalAlignment: Text.AlignHCenter
                                                verticalAlignment: Text.AlignVCenter
                                                elide: Text.ElideRight
                                            }

                                            MouseArea {
                                                id: actionMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: actionButton.modelData.invoke()
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
