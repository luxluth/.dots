import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import "Core"
import "Services"
import "Components"
import "Assets"

// Everything drawn on the lock screen. Knows nothing about passwords: whoever shows it
// answers `submitted` with field.reject() or by unlocking.
FocusScope {
    id: root

    property var picture
    // Everything but the wallpaper rises in when true, and leaves when false
    property bool shown: false
    property real reveal: shown ? 1 : 0
    Behavior on reveal {
        NumberAnimation {
            duration: root.shown ? 480 : 180
            easing.type: root.shown ? Easing.OutCubic : Easing.InCubic
        }
    }
    property int notifications: 0
    property alias field: field
    property bool capsLock: false

    signal submitted(string text)

    readonly property color ink: "#fff8f4"

    // Always the dark set: its light tones are the readable ones on a wallpaper
    Colors {
        id: palette_
        context: QtObject {
            property string theme: "prefer-dark"
        }
    }

    Power {
        id: power
    }

    MediaPlayer {
        id: media
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Process {
        id: capsCheck
        running: true
        command: ["sh", "-c", "hyprctl devices -j | grep -c '\"capsLock\": true'"]
        stdout: StdioCollector {
            onStreamFinished: root.capsLock = parseInt(text) > 0
        }
    }

    Wallpaper {
        anchors.fill: parent
        picture: root.picture
        blocking: true
    }

    Item {
        id: overlay
        anchors.fill: parent
        opacity: root.reveal

        // Keeps the corners readable on bright wallpapers
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 240
            gradient: Gradient {
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 1; color: "#80000000" }
            }
        }
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: 130
            gradient: Gradient {
                GradientStop { position: 0; color: "#59000000" }
                GradientStop { position: 1; color: "transparent" }
            }
        }

        // Clock
        Text {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 60 + 40 * (1 - root.reveal)
            scale: 0.96 + 0.04 * root.reveal
            text: Qt.formatTime(clock.date, "hh mm AP").slice(0, 5)
            color: root.ink
            font.family: palette_.fontFamily
            // 440 on a 1600 wide screen
            font.pixelSize: Math.round(root.width * 0.275)
            font.bold: true
            font.letterSpacing: -root.width * 0.0088
            // Real outlines: the default glyph cache shows corners at this size
            renderType: Text.CurveRendering

            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: "black"
                shadowOpacity: 0.35
                shadowBlur: 1
                blurMax: 48
                shadowVerticalOffset: 6
            }
        }

        // Status
        RowLayout {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 36
            spacing: 22

            RowLayout {
                spacing: 7
                visible: root.notifications > 0
                CImage {
                    Layout.preferredWidth: 18
                    Layout.preferredHeight: 18
                    iconSource: Icons.bell
                    coloring: root.ink
                }
                Text {
                    text: root.notifications
                    color: root.ink
                    font.family: palette_.fontFamily
                    font.pixelSize: 16
                    font.bold: true
                }
            }

            RowLayout {
                spacing: 5
                visible: power.battery !== null
                CImage {
                    Layout.preferredWidth: 17
                    Layout.preferredHeight: 17
                    iconSource: Icons.zap
                    coloring: root.ink
                    visible: !UPower.onBattery
                }
                Text {
                    text: Math.round((power.battery?.percentage ?? 0) * 100) + "%"
                    color: power.batteryLow && UPower.onBattery ? palette_.red : root.ink
                    font.family: palette_.fontFamily
                    font.pixelSize: 16
                    font.bold: true
                    font.features: palette_.fixedDigits
                }
            }
        }

        // Music. Stays after a pause, so it can be resumed from here.
        RowLayout {
            id: music
            readonly property MprisPlayer player: media.activePlayer
            property bool heard: false
            readonly property bool playing: player?.playbackState === MprisPlaybackState.Playing
            onPlayingChanged: {
                if (playing)
                    heard = true;
            }

            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.margins: 40
            anchors.bottomMargin: 40 - 16 * (1 - root.reveal)
            spacing: 16
            visible: player !== null && heard

            ColumnLayout {
                spacing: 2
                Text {
                    Layout.maximumWidth: 380
                    text: music.player?.trackTitle || "Unknown title"
                    color: root.ink
                    elide: Text.ElideRight
                    font.family: palette_.fontFamily
                    font.pixelSize: 19
                    font.bold: true
                }
                Text {
                    Layout.maximumWidth: 380
                    text: music.player?.trackArtist || "Unknown artist"
                    color: Qt.alpha(root.ink, 0.75)
                    elide: Text.ElideRight
                    font.family: palette_.fontFamily
                    font.pixelSize: 15
                }
            }

            Rectangle {
                Layout.leftMargin: 6
                Layout.preferredWidth: 48
                Layout.preferredHeight: 48
                // Same morph as the panel: pill when paused, rounded square while playing
                radius: playMouse.pressed ? 10 : (music.playing ? 15 : 24)
                color: palette_.accent
                visible: music.player?.canTogglePlaying ?? false
                Behavior on radius {
                    NumberAnimation {
                        duration: 260
                        easing.type: Easing.OutBack
                    }
                }
                CImage {
                    anchors.centerIn: parent
                    width: 20
                    height: 20
                    iconSource: music.playing ? Icons.pause : Icons.play
                    coloring: palette_.md3.on_primary
                }
                MouseArea {
                    id: playMouse
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: music.player.togglePlaying()
                }
            }
        }

        // Password
        ColumnLayout {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 40
            anchors.bottomMargin: 40 - 16 * (1 - root.reveal)
            spacing: 4

            Text {
                Layout.alignment: Qt.AlignRight
                visible: root.capsLock
                text: "Caps Lock"
                color: palette_.accent
                font.family: palette_.fontFamily
                font.pixelSize: 14
                font.bold: true
            }

            PasswordField {
                id: field
                Layout.alignment: Qt.AlignRight
                focus: true
                fontFamily: palette_.fontFamily
                foreground: root.ink
                accent: palette_.accent
                onSubmitted: text => root.submitted(text)
                onKeyPressed: key => {
                    if (key === Qt.Key_CapsLock)
                        capsDelay.restart();
                }
            }
        }

    }

    // The compositor flips the state just after the key arrives
    Timer {
        id: capsDelay
        interval: 60
        onTriggered: capsCheck.running = true
    }
}
