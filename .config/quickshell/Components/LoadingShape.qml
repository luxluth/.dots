import QtQuick
import QtQuick.Shapes

// Material 3 expressive loading indicator: one solid shape that keeps turning while it
// morphs through a set of rounded polygons.
Item {
    id: root

    property bool running: visible
    property color color: "white"

    implicitWidth: 24
    implicitHeight: 24

    // Each shape is a radius for a given angle: n lobes of some depth, or an oval
    readonly property var shapes: [
        { lobes: 8, depth: 0.2 },
        { lobes: 5, depth: 0.16 },
        { oval: 0.62 },
        { lobes: 4, depth: 0.24 },
        { lobes: 7, depth: 0.16 },
        { lobes: 3, depth: 0.22 },
        { oval: 0.75 }
    ]
    property int from: 0
    readonly property int to: (from + 1) % shapes.length
    property real morph: 0
    property real turn: 0

    function radiusAt(shape, angle) {
        if (shape.oval) {
            const c = Math.cos(angle);
            const s = Math.sin(angle) / shape.oval;
            return 1 / Math.sqrt(c * c + s * s);
        }
        return 1 - shape.depth * (0.5 - 0.5 * Math.cos(shape.lobes * angle));
    }

    function outline() {
        const a = shapes[from];
        const b = shapes[to];
        const size = Math.min(width, height) / 2;
        const points = [];
        const steps = 72;
        for (let i = 0; i <= steps; i++) {
            const angle = 2 * Math.PI * i / steps;
            const r = size * (radiusAt(a, angle) * (1 - morph) + radiusAt(b, angle) * morph);
            points.push(Qt.point(width / 2 + r * Math.cos(angle), height / 2 + r * Math.sin(angle)));
        }
        return points;
    }

    SequentialAnimation {
        running: root.running
        loops: Animation.Infinite

        ParallelAnimation {
            NumberAnimation {
                target: root
                property: "morph"
                from: 0
                to: 1
                duration: 550
                easing.type: Easing.InOutBack
                easing.overshoot: 1
            }
            NumberAnimation {
                target: root
                property: "turn"
                from: 0
                to: 90
                duration: 550
                easing.type: Easing.InOutCubic
            }
        }
        ScriptAction {
            script: {
                root.from = root.to;
                root.morph = 0;
            }
        }
        PauseAnimation {
            duration: 60
        }
    }

    NumberAnimation on rotation {
        running: root.running
        loops: Animation.Infinite
        from: 0
        to: 360
        duration: 4600
    }

    Shape {
        anchors.fill: parent
        rotation: root.turn
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: -1
            fillColor: root.color

            PathPolyline {
                path: root.outline()
            }
        }
    }
}
