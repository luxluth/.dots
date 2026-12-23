import QtQuick
import "Components"

// Bare field in the corner: a label when empty, dots while typing. Never holds on to the
// text once it has been handed over. A FocusScope, so focusing it focuses the hidden input.
FocusScope {
    id: root

    property string fontFamily: "sans"
    property color foreground: "white"
    property color accent: "white"
    property color error: "#ffb4ab"
    property string placeholder: "パスワード"

    property bool checking: false
    property int attempts: 0
    property bool wrong: false
    readonly property int count: input.length

    signal submitted(string text)
    signal keyPressed(int key)

    implicitWidth: 340
    implicitHeight: 40

    function reject() {
        checking = false;
        attempts++;
        wrong = true;
        shake.restart();
        input.forceActiveFocus();
    }

    function clear() {
        input.clear();
        wrong = false;
    }

    TextInput {
        id: input
        width: 1
        height: 1
        opacity: 0
        focus: true
        echoMode: TextInput.NoEcho
        readOnly: root.checking
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
        onTextEdited: root.wrong = false
        Keys.onPressed: event => {
            root.keyPressed(event.key);
            const wipe = event.key === Qt.Key_Escape || (event.key === Qt.Key_Backspace && (event.modifiers & Qt.ControlModifier));
            if (wipe && !root.checking) {
                root.clear();
                event.accepted = true;
            }
        }
        onAccepted: {
            if (root.checking || length === 0)
                return;
            const secret = text;
            root.checking = true;
            clear();
            root.submitted(secret);
        }
    }

    Item {
        id: content
        width: parent.width
        height: parent.height

        SequentialAnimation {
            id: shake
            NumberAnimation { target: content; property: "x"; to: -14; duration: 50 }
            NumberAnimation { target: content; property: "x"; to: 12; duration: 70 }
            NumberAnimation { target: content; property: "x"; to: -8; duration: 70 }
            NumberAnimation { target: content; property: "x"; to: 5; duration: 60 }
            NumberAnimation { target: content; property: "x"; to: 0; duration: 60 }
        }

        Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: root.count === 0 && !root.checking
            text: root.wrong ? `違います (${root.attempts})` : root.placeholder
            color: root.wrong ? root.error : root.foreground
            font.family: root.fontFamily
            font.pixelSize: 20
            font.bold: true
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 9
            visible: !root.checking

            Repeater {
                // Stops growing at 14, which also hides how long the password is
                model: Math.min(root.count, 14)
                delegate: Rectangle {
                    width: 13
                    height: 13
                    radius: width / 2
                    color: root.foreground
                    NumberAnimation on scale {
                        from: 0
                        to: 1
                        duration: 220
                        easing.type: Easing.OutBack
                        easing.overshoot: 2.5
                    }
                }
            }
        }

        LoadingShape {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 34
            height: 34
            color: root.accent
            visible: root.checking
        }
    }
}
