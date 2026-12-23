import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Io
import Quickshell.Services.Mpris
import "../Assets/"
import "../Components/"
import "../Core"

ClippingRectangle {
    id: mprisRoot

    required property Colors colors
    required property Context context

    radius: colors.radiusMedium
    color: Qt.tint(colors.contrast, Qt.alpha(accent, 0.12))
    clip: true

    property var player: context.media.activePlayer

    property string localArtPath: ""
    property string lastDownloadedUrl: ""

    onPlayerChanged: updateArtSource()

    Connections {
        target: mprisRoot.player ? mprisRoot.player : null
        ignoreUnknownSignals: true
        function onTrackArtUrlChanged() {
            mprisRoot.updateArtSource();
        }
    }

    Component.onCompleted: updateArtSource()

    Process {
        id: artDownloader
        running: false

        property string destPath: ""

        function download(url, dest) {
            if (running) {
                running = false;
            }
            destPath = dest;
            // url comes from the player: pass it as an argument, never as shell code
            command = ["sh", "-c", 'rm -f /tmp/mpris_art_*.png; exec curl -g -s -L -o "$1" "$2"', "sh", dest, url];
            running = true;
        }

        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                mprisRoot.localArtPath = "file://" + destPath;
            }
        }
    }

    function updateArtSource() {
        if (!mprisRoot.player || !mprisRoot.player.trackArtUrl) {
            mprisRoot.localArtPath = "";
            mprisRoot.lastDownloadedUrl = "";
            return;
        }

        let url = mprisRoot.player.trackArtUrl;
        if (url.indexOf("http://") === 0 || url.indexOf("https://") === 0) {
            if (url === mprisRoot.lastDownloadedUrl) {
                return;
            }
            mprisRoot.lastDownloadedUrl = url;

            let timestamp = new Date().getTime();
            let dest = "/tmp/mpris_art_" + timestamp + ".png";
            artDownloader.download(url, dest);
        } else {
            mprisRoot.localArtPath = url;
            mprisRoot.lastDownloadedUrl = "";
        }
    }

    function switchToNextPlayer() {
        const list = mprisRoot.context.media.players;
        if (list.length <= 1)
            return;
        let idx = list.indexOf(mprisRoot.player);
        if (idx === -1) {
            mprisRoot.context.media.activePlayer = list[0];
        } else {
            mprisRoot.context.media.activePlayer = list[(idx + 1) % list.length];
        }
    }

    function switchToPreviousPlayer() {
        const list = mprisRoot.context.media.players;
        if (list.length <= 1)
            return;
        let idx = list.indexOf(mprisRoot.player);
        if (idx === -1) {
            mprisRoot.context.media.activePlayer = list[list.length - 1];
        } else {
            mprisRoot.context.media.activePlayer = list[(idx - 1 + list.length) % list.length];
        }
    }

    // Whether the panel is on screen; no need to track progress otherwise
    property bool active: true

    readonly property bool isPlaying: mprisRoot.player?.playbackState === MprisPlaybackState.Playing
    readonly property bool isLive: mprisRoot.player && (mprisRoot.player.length <= 0 || mprisRoot.player.length > 86400 || !isFinite(mprisRoot.player.length))

    ColorQuantizer {
        id: coverColors
        source: mprisRoot.localArtPath
        depth: 3
        rescaleSize: 64
    }

    // Most vivid color of the cover, moved to a lightness that stays readable on the
    // current theme. Grey covers fall back to the matugen accent.
    readonly property color coverAccent: {
        const fallback = mprisRoot.colors.accent;
        if (!mprisRoot.localArtPath)
            return fallback;
        let best = null;
        let bestScore = 0.12;
        for (const c of coverColors.colors) {
            const score = c.hslSaturation * (1 - Math.abs(c.hslLightness - 0.5) * 2);
            if (score > bestScore) {
                best = c;
                bestScore = score;
            }
        }
        if (!best)
            return fallback;
        return Qt.hsla(best.hslHue, Math.min(best.hslSaturation, 0.6), mprisRoot.colors.isDarkThemed ? 0.75 : 0.3, 1);
    }

    property color accent: coverAccent
    Behavior on accent {
        ColorAnimation {
            duration: 300
        }
    }

    // Nothing playing
    ColumnLayout {
        anchors.centerIn: parent
        spacing: 12
        visible: !mprisRoot.player

        CImage {
            Layout.alignment: Qt.AlignHCenter
            iconSource: Icons.audioLines
            width: 32
            height: 32
            coloring: mprisRoot.colors.transparentFg
        }

        Text {
            text: "Nothing playing"
            color: mprisRoot.colors.transparentFg
            font.family: mprisRoot.colors.fontFamily
            font.pixelSize: 14
            font.bold: true
        }
    }

    Item {
        anchors.fill: parent
        visible: !!mprisRoot.player

        // Trackpad 2-finger horizontal scroll/swipe & single-finger drag detector
        MouseArea {
            id: swipeDetector
            anchors.fill: parent
            z: -1

            property real startX: 0
            property real startY: 0
            readonly property real minSwipeDistance: 40
            readonly property real maxVerticalDeviation: 40
            property real lastScrollTime: 0

            onPressed: mouse => {
                startX = mouse.x;
                startY = mouse.y;
            }

            onReleased: mouse => {
                let deltaX = mouse.x - startX;
                let deltaY = mouse.y - startY;

                if (Math.abs(deltaY) < maxVerticalDeviation) {
                    if (deltaX > minSwipeDistance) {
                        mprisRoot.switchToPreviousPlayer();
                    } else if (deltaX < -minSwipeDistance) {
                        mprisRoot.switchToNextPlayer();
                    }
                }
            }

            onWheel: wheel => {
                if (wheel.angleDelta.x !== 0) {
                    let now = new Date().getTime();
                    if (now - lastScrollTime > 300) {
                        lastScrollTime = now;
                        if (wheel.angleDelta.x > 0) {
                            mprisRoot.switchToPreviousPlayer();
                        } else if (wheel.angleDelta.x < 0) {
                            mprisRoot.switchToNextPlayer();
                        }
                    }
                }
            }
        }

        // Touchscreen 2-finger horizontal swipe detector
        MultiPointTouchArea {
            id: touchDetector
            anchors.fill: parent
            z: -1

            property real startX: 0
            property real startY: 0
            property bool gestureActive: false
            readonly property real minSwipeDistance: 40
            readonly property real maxVerticalDeviation: 40

            onPressed: touchPoints => {
                if (touchPoints.length === 2) {
                    startX = (touchPoints[0].x + touchPoints[1].x) / 2;
                    startY = (touchPoints[0].y + touchPoints[1].y) / 2;
                    gestureActive = true;
                } else {
                    gestureActive = false;
                }
            }

            onReleased: touchPoints => {
                if (gestureActive && touchPoints.length === 2) {
                    let currentX = (touchPoints[0].x + touchPoints[1].x) / 2;
                    let currentY = (touchPoints[0].y + touchPoints[1].y) / 2;
                    let deltaX = currentX - startX;
                    let deltaY = currentY - startY;

                    if (Math.abs(deltaY) < maxVerticalDeviation) {
                        if (deltaX > minSwipeDistance) {
                            mprisRoot.switchToPreviousPlayer();
                        } else if (deltaX < -minSwipeDistance) {
                            mprisRoot.switchToNextPlayer();
                        }
                    }
                }
                gestureActive = false;
            }
        }

        Timer {
            running: mprisRoot.active && mprisRoot.isPlaying
            interval: 500
            repeat: true
            triggeredOnStart: true
            onTriggered: mprisRoot.player?.positionChanged()
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 0

            // Cover and track details
            RowLayout {
                Layout.fillWidth: true
                spacing: 14

                ClippingRectangle {
                    implicitWidth: 84
                    implicitHeight: 84
                    radius: mprisRoot.colors.radiusExtraLarge
                    color: Qt.alpha(mprisRoot.accent, 0.18)

                    CImage {
                        anchors.centerIn: parent
                        width: 32
                        height: 32
                        iconSource: Icons.audioLines
                        coloring: mprisRoot.accent
                        visible: cover.status !== Image.Ready
                    }

                    Image {
                        id: cover
                        anchors.fill: parent
                        source: mprisRoot.localArtPath
                        sourceSize: Qt.size(256, 256)
                        fillMode: Image.PreserveAspectCrop
                        smooth: true
                        mipmap: true
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 3

                    Text {
                        text: mprisRoot.player?.trackTitle || "Unknown title"
                        color: mprisRoot.colors.fg
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        font {
                            family: mprisRoot.colors.fontFamily
                            pixelSize: 17
                            bold: true
                        }
                    }

                    Text {
                        text: mprisRoot.player?.trackArtist || "Unknown artist"
                        color: mprisRoot.accent
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        font {
                            family: mprisRoot.colors.fontFamily
                            pixelSize: 13
                            bold: true
                        }
                    }

                    // One mark per player, click to switch
                    RowLayout {
                        Layout.topMargin: 5
                        spacing: 5
                        visible: mprisRoot.context.media.players.length > 1

                        Repeater {
                            model: mprisRoot.context.media.players
                            delegate: Rectangle {
                                id: dot
                                required property var modelData
                                readonly property bool current: mprisRoot.player === modelData

                                implicitWidth: current ? 20 : 6
                                implicitHeight: 6
                                radius: 3
                                color: current ? mprisRoot.accent : Qt.alpha(mprisRoot.accent, 0.3)

                                Behavior on implicitWidth {
                                    NumberAnimation {
                                        duration: 200
                                        easing.type: Easing.OutCubic
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: mprisRoot.context.media.activePlayer = dot.modelData
                                }
                            }
                        }
                    }
                }
            }

            // Progress
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true

                ColumnLayout {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    visible: !mprisRoot.isLive

                    WavyProgress {
                        id: seekBar
                        Layout.fillWidth: true

                        readonly property real length: Math.max(0, mprisRoot.player?.length ?? 0)

                        value: length > 0 ? mprisRoot.player.position / length : 0
                        running: mprisRoot.active && mprisRoot.isPlaying && !mprisRoot.isLive
                        interactive: mprisRoot.player?.canSeek ?? false
                        color: mprisRoot.accent

                        onSeekRequested: v => {
                            if (mprisRoot.player && length > 0)
                                mprisRoot.player.position = v * length;
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: mprisRoot.context.media.formatTime(seekBar.displayValue * seekBar.length)
                            color: mprisRoot.colors.md3.on_surface_variant
                            font.family: mprisRoot.colors.fontFamily
                            font.features: mprisRoot.colors.fixedDigits
                            font.pixelSize: 12
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        Text {
                            text: mprisRoot.context.media.formatTime(seekBar.length)
                            color: mprisRoot.colors.md3.on_surface_variant
                            font.family: mprisRoot.colors.fontFamily
                            font.features: mprisRoot.colors.fixedDigits
                            font.pixelSize: 12
                        }
                    }
                }

                // Live streams have no position to show
                Row {
                    anchors.centerIn: parent
                    spacing: 8
                    visible: mprisRoot.isLive

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 8
                        height: 8
                        radius: 4
                        color: mprisRoot.colors.red
                        opacity: mprisRoot.isPlaying ? 1 : 0.4
                    }

                    Text {
                        text: "Live"
                        color: mprisRoot.colors.red
                        font.family: mprisRoot.colors.fontFamily
                        font.pixelSize: 14
                        font.bold: true
                    }
                }
            }

            // Button group: the pressed button takes room from its neighbours
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                MediaButton {
                    id: previousButton
                    implicitWidth: 60 + (pressed ? 12 : (playButton.pressed ? -8 : 0))
                    accent: mprisRoot.accent
                    onAccent: mprisRoot.colors.contrast
                    foreground: mprisRoot.colors.fg
                    icon: Icons.forward
                    iconRotation: 180
                    available: mprisRoot.player?.canGoPrevious ?? false
                    onActivated: mprisRoot.player.previous()

                    Behavior on implicitWidth {
                        NumberAnimation {
                            duration: 220
                            easing.type: Easing.OutBack
                        }
                    }
                }

                // Pill when paused, rounded square when playing
                MediaButton {
                    id: playButton
                    Layout.fillWidth: true
                    accent: mprisRoot.accent
                    onAccent: mprisRoot.colors.contrast
                    foreground: mprisRoot.colors.fg
                    filled: true
                    squared: mprisRoot.isPlaying
                    iconSize: 24
                    icon: mprisRoot.isPlaying ? Icons.pause : Icons.play
                    onActivated: mprisRoot.isPlaying ? mprisRoot.player.pause() : mprisRoot.player.play()
                }

                MediaButton {
                    id: nextButton
                    implicitWidth: 60 + (pressed ? 12 : (playButton.pressed ? -8 : 0))
                    accent: mprisRoot.accent
                    onAccent: mprisRoot.colors.contrast
                    foreground: mprisRoot.colors.fg
                    icon: Icons.forward
                    available: mprisRoot.player?.canGoNext ?? false
                    onActivated: mprisRoot.player.next()

                    Behavior on implicitWidth {
                        NumberAnimation {
                            duration: 220
                            easing.type: Easing.OutBack
                        }
                    }
                }
            }
        }
    }

    // Drawn on top of all children so the outline is never covered
    Rectangle {
        anchors.fill: parent
        color: "transparent"
        border.color: mprisRoot.colors.border
        border.width: 2
        radius: mprisRoot.radius
    }
}
