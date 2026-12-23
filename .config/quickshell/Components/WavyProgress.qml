import QtQuick
import QtQuick.Shapes

// Material 3 expressive progress bar: a wave for the elapsed part, a gap, then a flat
// track ending in a stop dot. The wave travels while `running` and flattens otherwise.
Item {
    id: root

    property real value: 0
    property bool running: false
    property bool interactive: false
    property color color: "white"
    property color trackColor: Qt.alpha(color, 0.22)

    property real thickness: 7
    property real waveHeight: 3
    property real wavelength: 38

    readonly property alias pressed: pointer.pressed
    // The value being shown: follows the pointer while dragging
    readonly property real displayValue: pressed ? dragValue : Math.max(0, Math.min(1, value))
    property real dragValue: 0

    // Emitted once, when the drag ends
    signal seekRequested(real newValue)

    implicitHeight: 20

    readonly property bool grabbed: interactive && (pointer.containsMouse || pressed)
    readonly property real radius: thickness / 2
    readonly property real midY: height / 2
    readonly property real headX: Math.max(radius, width * displayValue - radius)
    property real gap: grabbed ? 12 : 5
    property real amplitude: running && !pressed ? waveHeight : 0
    property real phase: 0

    Behavior on gap {
        NumberAnimation {
            duration: 150
            easing.type: Easing.OutCubic
        }
    }
    Behavior on amplitude {
        NumberAnimation {
            duration: 300
            easing.type: Easing.InOutCubic
        }
    }

    NumberAnimation on phase {
        running: root.running
        loops: Animation.Infinite
        from: 0
        to: root.wavelength
        duration: 2000
    }

    // The sine from the left end to the head, as cubic curves matching its slope at each joint
    function wavePath() {
        const k = 2 * Math.PI / wavelength;
        const from = radius;
        const length = Math.max(0.01, headX - from);
        const steps = Math.max(1, Math.ceil(length / (wavelength / 6)));
        const h = length / steps;
        const y = x => midY + amplitude * Math.sin(k * (x - phase));
        const slope = x => amplitude * k * Math.cos(k * (x - phase));

        let path = `M ${from} ${y(from)}`;
        for (let i = 0; i < steps; i++) {
            const a = from + i * h;
            const b = a + h;
            path += ` C ${a + h / 3} ${y(a) + slope(a) * h / 3} ${b - h / 3} ${y(b) - slope(b) * h / 3} ${b} ${y(b)}`;
        }
        return path;
    }

    // Elapsed part
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.color
            strokeWidth: root.thickness
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            capStyle: ShapePath.RoundCap

            PathSvg {
                path: root.wavePath()
            }
        }
    }

    // Remaining part
    Rectangle {
        id: track
        x: root.headX + root.radius + root.gap
        width: Math.max(0, root.width - x)
        height: root.thickness
        radius: root.radius
        anchors.verticalCenter: parent.verticalCenter
        visible: width >= root.thickness
        color: root.trackColor

        Rectangle {
            width: 4
            height: 4
            radius: 2
            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: (root.thickness - width) / 2
            color: root.color
        }
    }

    // Handle, only while the pointer is on the bar
    Rectangle {
        x: Math.min(root.width - width, root.headX + root.radius + root.gap / 2 - width / 2)
        anchors.verticalCenter: parent.verticalCenter
        width: 4
        height: parent.height
        radius: 2
        color: root.color
        opacity: root.grabbed ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: 150
            }
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor

        // Not named "track": the id above would win over it
        function updateDrag(mouseX) {
            root.dragValue = Math.max(0, Math.min(1, mouseX / width));
        }

        onPressed: mouse => updateDrag(mouse.x)
        onPositionChanged: mouse => {
            if (pressed)
                updateDrag(mouse.x);
        }
        onReleased: root.seekRequested(root.dragValue)
    }
}
