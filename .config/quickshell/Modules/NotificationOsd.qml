pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQml
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications

import "../Components"
import "../Core"
import "../Assets"

// Notification popups, newest in front with older ones peeking out below.
// Only the front one counts down, so every notification of a burst gets its turn.
// Hovering fans the stack out and pauses the countdown.
Item {
    id: root
    required property Colors colors
    required property Context context

    readonly property int maxPopups: 3
    property bool hovered: false

    // { notification }, newest first
    ListModel {
        id: popups
    }

    function isCritical(n) {
        return n?.urgency === NotificationUrgency.Critical;
    }

    function push(n) {
        for (let i = 0; i < popups.count; i++) {
            if (popups.get(i).notification === n)
                return;
        }
        popups.insert(0, {
            notification: n
        });

        // Make room by dropping the oldest popup, critical ones last. It stays in the panel.
        while (popups.count > maxPopups) {
            let victim = popups.count - 1;
            for (let i = popups.count - 1; i > 0; i--) {
                if (!isCritical(popups.get(i).notification)) {
                    victim = i;
                    break;
                }
            }
            popups.remove(victim);
        }
    }

    Connections {
        target: root.context
        function onNotificationReceived(n) {
            if (!root.context.dnd)
                root.push(n);
        }
    }

    LazyLoader {
        active: popups.count > 0

        PanelWindow {
            id: window

            screen: root.context.focusedScreen

            anchors {
                top: true
            }
            margins.top: 60

            // Tall enough for a fanned out stack; the mask lets clicks through everywhere else
            implicitWidth: 320
            implicitHeight: 700
            mask: Region {
                item: stack
            }

            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "qs-notification"
            WlrLayershell.exclusiveZone: -1

            Component.onDestruction: root.hovered = false

            Item {
                id: stack

                readonly property int peek: 7
                readonly property int inset: 14
                readonly property int gap: 8
                readonly property bool fanned: root.hovered

                property real frontHeight: 0
                property bool frontCritical: false

                width: parent.width
                height: 0

                function relayout() {
                    const alive = [];
                    for (let i = 0; i < cards.count; i++) {
                        const card = cards.itemAt(i);
                        if (card && !card.leaving)
                            alive.push(card);
                    }
                    if (alive.length === 0)
                        return;

                    frontHeight = alive[0].naturalHeight;
                    frontCritical = root.isCritical(alive[0].notification);

                    let y = 0;
                    alive.forEach((card, slot) => {
                        card.slot = slot;
                        card.y = fanned ? y : slot * peek;
                        y += card.naturalHeight + gap;
                    });
                    height = fanned ? y - gap : frontHeight + (alive.length - 1) * peek;
                }

                onFannedChanged: relayout()

                HoverHandler {
                    onHoveredChanged: root.hovered = hovered
                }

                Repeater {
                    id: cards
                    model: popups
                    onCountChanged: Qt.callLater(stack.relayout)

                    delegate: Item {
                        id: card

                        required property int index
                        required property Notification notification

                        property int slot: 0
                        property bool leaving: false
                        property bool placed: false
                        property bool expanded: root.context.notifier.buttonActions(notification).length > 0

                        readonly property int depth: stack.fanned ? 0 : slot
                        readonly property real naturalHeight: content.implicitHeight + 20

                        property real hiddenTop: depth === 0 ? 0 : Math.max(0, stack.frontHeight - stack.peek - 1)
                        Behavior on hiddenTop {
                            enabled: card.placed
                            NumberAnimation {
                                duration: 200
                                easing.type: Easing.OutCubic
                            }
                        }

                        function leave() {
                            if (leaving)
                                return;
                            leaving = true;
                            stack.relayout();
                            enterAnim.stop();
                            exitAnim.start();
                        }

                        onNaturalHeightChanged: Qt.callLater(stack.relayout)
                        Component.onCompleted: Qt.callLater(() => {
                            if (card)
                                card.placed = true;
                        })

                        z: -index
                        x: depth * stack.inset
                        width: stack.width - 2 * x
                        height: depth === 0 ? naturalHeight : stack.frontHeight

                        opacity: 0
                        scale: 0.9
                        transformOrigin: Item.Top
                        transform: Translate {
                            id: trans
                            y: -50
                        }

                        Behavior on x {
                            enabled: card.placed
                            NumberAnimation {
                                duration: 200
                                easing.type: Easing.OutCubic
                            }
                        }
                        Behavior on y {
                            enabled: card.placed
                            NumberAnimation {
                                duration: 200
                                easing.type: Easing.OutCubic
                            }
                        }
                        Behavior on height {
                            enabled: card.placed
                            NumberAnimation {
                                duration: 200
                                easing.type: Easing.OutCubic
                            }
                        }

                        // Keep a closed notification alive until the exit animation is done
                        RetainableLock {
                            object: card.notification
                            locked: true
                        }

                        Connections {
                            target: card.notification
                            function onClosed() {
                                card.leave();
                            }
                        }

                        Timer {
                            interval: card.notification?.expireTimeout > 0 ? card.notification.expireTimeout : 4000
                            // Critical ones wait for the user, without holding up those behind them
                            running: !root.hovered && !card.leaving && !root.isCritical(card.notification) && (card.slot === 0 || stack.frontCritical)
                            onTriggered: {
                                if (card.notification?.transient)
                                    card.notification.expire();
                                card.leave();
                            }
                        }

                        ParallelAnimation {
                            id: enterAnim
                            running: true
                            NumberAnimation {
                                target: card
                                property: "scale"
                                to: 1.0
                                duration: 200
                                easing.type: Easing.OutBack
                            }
                            NumberAnimation {
                                target: card
                                property: "opacity"
                                to: 1
                                duration: 150
                            }
                            NumberAnimation {
                                target: trans
                                property: "y"
                                to: 0
                                duration: 250
                                easing.type: Easing.OutQuart
                            }
                        }

                        ParallelAnimation {
                            id: exitAnim
                            onFinished: popups.remove(card.index)
                            NumberAnimation {
                                target: card
                                property: "scale"
                                to: 0.9
                                duration: 150
                                easing.type: Easing.InQuad
                            }
                            NumberAnimation {
                                target: card
                                property: "opacity"
                                to: 0
                                duration: 100
                            }
                            NumberAnimation {
                                target: trans
                                property: "y"
                                to: -50
                                duration: 150
                                easing.type: Easing.InQuad
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: card.depth === 0
                            onClicked: {
                                const action = root.context.notifier.defaultAction(card.notification);
                                if (action) {
                                    action.invoke();
                                    card.leave();
                                }
                            }
                        }

                        // The cards are translucent: draw only the edge that peeks out, or the
                        // outlines behind would show through the front card
                        Item {
                            y: card.hiddenTop
                            width: card.width
                            height: card.height - card.hiddenTop
                            clip: card.hiddenTop > 0

                            Rectangle {
                                y: -card.hiddenTop
                                width: card.width
                                height: card.height
                                radius: root.colors.radiusOsd
                                color: Qt.rgba(root.colors.bg.r, root.colors.bg.g, root.colors.bg.b, 0.9)
                                border.width: 1
                                border.color: Qt.rgba(root.colors.fg.r, root.colors.fg.g, root.colors.fg.b, 0.1)

                                ColumnLayout {
                                    id: content
                                    // Cards behind the front one only show their edge
                                    opacity: card.depth === 0 ? 1 : 0
                                    enabled: card.depth === 0
                                    Behavior on opacity {
                                        NumberAnimation {
                                            duration: 150
                                        }
                                    }
                                    anchors {
                                        left: parent.left
                                        right: parent.right
                                        top: parent.top
                                        margins: 10
                                        leftMargin: 15
                                        rightMargin: 15
                                    }
                                    spacing: 10

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 10

                                        Image {
                                            Layout.preferredWidth: 24
                                            Layout.preferredHeight: 24
                                            Layout.alignment: card.expanded ? Qt.AlignTop : Qt.AlignVCenter
                                            source: card.notification?.image || Quickshell.iconPath(card.notification?.desktopEntry || card.notification?.appName || card.notification?.appIcon || "application-x-executable", "application-x-executable")
                                            fillMode: Image.PreserveAspectFit
                                            smooth: true
                                            mipmap: true
                                        }

                                        Text {
                                            id: notifText
                                            Layout.fillWidth: true
                                            Layout.alignment: card.expanded ? Qt.AlignTop : Qt.AlignVCenter
                                            text: "<b>" + (card.notification?.summary ?? "") + "</b> " + (card.notification?.body ?? "")
                                            textFormat: Text.StyledText
                                            color: root.colors.fg
                                            font.family: root.colors.fontFamily
                                            font.pixelSize: 13
                                            elide: Text.ElideRight
                                            wrapMode: card.expanded ? Text.WordWrap : Text.NoWrap
                                            maximumLineCount: card.expanded ? 99 : 1
                                        }

                                        CImage {
                                            iconSource: Icons.chevronRight
                                            rotation: card.expanded ? 90 : 0
                                            width: 16
                                            height: 16
                                            visible: notifText.truncated || card.expanded
                                            Layout.alignment: card.expanded ? Qt.AlignTop : Qt.AlignVCenter

                                            scale: expandButton.containsPress ? 0.85 : 1.0

                                            Behavior on rotation {
                                                NumberAnimation {
                                                    duration: 100
                                                }
                                            }

                                            Behavior on scale {
                                                NumberAnimation {
                                                    duration: 100
                                                }
                                            }

                                            MouseArea {
                                                id: expandButton
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: card.expanded = !card.expanded
                                            }
                                        }

                                        CImage {
                                            iconSource: Icons.close
                                            width: 16
                                            height: 16
                                            Layout.alignment: card.expanded ? Qt.AlignTop : Qt.AlignVCenter

                                            scale: closeButton.containsPress ? 0.85 : 1.0

                                            Behavior on scale {
                                                NumberAnimation {
                                                    duration: 100
                                                }
                                            }

                                            MouseArea {
                                                id: closeButton
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: () => {
                                                    if (card.notification)
                                                        card.notification.dismiss();
                                                    card.leave();
                                                }
                                            }
                                        }
                                    }

                                    RowLayout {
                                        visible: card.expanded && root.context.notifier.buttonActions(card.notification).length > 0
                                        Layout.fillWidth: true
                                        spacing: 10

                                        Repeater {
                                            model: root.context.notifier.buttonActions(card.notification)
                                            delegate: Rectangle {
                                                required property var modelData
                                                Layout.fillWidth: true
                                                height: 30
                                                color: actMouse.containsMouse ? Qt.rgba(root.colors.fg.r, root.colors.fg.g, root.colors.fg.b, 0.1) : "transparent"
                                                radius: root.colors.radiusLarge
                                                border.width: 1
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
                                                    text: modelData.text
                                                    color: root.colors.fg
                                                    font.family: root.colors.fontFamily
                                                    font.pixelSize: 12
                                                    font.bold: true
                                                    horizontalAlignment: Text.AlignHCenter
                                                    verticalAlignment: Text.AlignVCenter
                                                    elide: Text.ElideRight
                                                }

                                                MouseArea {
                                                    id: actMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        modelData.invoke();
                                                        card.leave();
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
    }
}
