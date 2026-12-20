import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.modules.common

// The "square" look of the second visualizer (Visualizer2Widget.qml): the album cover
// as a rounded square in the middle, with bars standing round its four sides, each one
// leaning straight out. The round version is end4-pC's ring shader; this one is plain
// QML, like ShaderBarsVisualizer.qml, and takes the same cava bands (`points`,
// ShaderVisualizerEngine.raw, 0..1000).
//
// The bands are laid out bass at the bottom middle, rising to the treble at the top
// middle, the same on both halves, so the two sides move together.
Item {
    id: root

    // This monitor's theme: Theme.of() gives the shell's own unless the monitor has one.
    readonly property var mt: Theme.of(QsWindow.window)

    property var points: []
    // The cover as a file url ("" = none yet: a plain plate is shown instead)
    property string coverUrl: ""
    property color color1: "#8EE3EF"
    property color color2: "#FF9ECB"

    readonly property int barCount: 72
    readonly property real side: Math.min(width, height)
    // The cover takes 60 % of the card; the bars live in the rest.
    readonly property real coverSide: side * 0.60
    readonly property real gap: Math.max(6, side * 0.025)
    readonly property real track: coverSide + 2 * gap          // the square the bars stand on
    readonly property real maxLen: Math.max(8, (side - track) / 2 - 4)
    readonly property real barW: Math.max(3, track * 4 / barCount * 0.55)
    property real maxValue: 1000

    // 0..1 for bar i
    function levelOf(i) {
        const raw = root.points
        if (!raw || raw.length === 0)
            return 0
        const t = (i + 0.5) / root.barCount
        const m = Math.abs(((t - 0.125 + 1) % 1) - 0.5) * 2      // 0 top middle .. 1 bottom middle
        const pos = (1 - m) * (raw.length - 1)
        const lo = Math.floor(pos)
        const hi = Math.min(raw.length - 1, lo + 1)
        const v = raw[lo] * (1 - (pos - lo)) + raw[hi] * (pos - lo)
        return Math.max(0, Math.min(1, v / root.maxValue))
    }

    property real activity: 0
    Behavior on activity {
        NumberAnimation { duration: 500; easing.type: Easing.OutCubic }
    }

    Timer {
        id: silence
        interval: 1000
        onTriggered: root.activity = 0
    }

    onPointsChanged: {
        if (points && points.some(p => p > 0)) {
            root.activity = 1
            silence.restart()
        }
    }

    ClippingRectangle {
        anchors.centerIn: parent
        width: root.coverSide
        height: root.coverSide
        radius: root.coverSide * 0.12
        color: mt.chipFill

        Image {
            anchors.fill: parent
            source: root.coverUrl
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(512, 512)
            asynchronous: true
            smooth: true
            visible: status === Image.Ready
        }
    }

    Repeater {
        model: root.barCount

        Rectangle {
            id: bar
            required property int index

            readonly property real d: ((index + 0.5) / root.barCount) * 4
            readonly property int sideNo: Math.min(3, Math.floor(d))
            readonly property real u: d - sideNo
            readonly property real h: root.track / 2
            // where the bar stands, from the middle of the card, and which way it points
            readonly property real px: sideNo === 0 ? -h + u * root.track
                : (sideNo === 1 ? h : (sideNo === 2 ? h - u * root.track : -h))
            readonly property real py: sideNo === 0 ? -h
                : (sideNo === 1 ? -h + u * root.track : (sideNo === 2 ? h : h - u * root.track))
            readonly property real level: root.levelOf(index)

            x: root.width / 2 + px
            y: root.height / 2 + py - root.barW / 2
            width: Math.max(root.barW, level * root.maxLen)
            height: root.barW
            radius: root.barW / 2
            transformOrigin: Item.Left
            rotation: sideNo * 90 - 90
            opacity: root.activity
            color: Qt.tint(root.color2, Qt.rgba(root.color1.r, root.color1.g, root.color1.b, level))

            Behavior on width { NumberAnimation { duration: 90 } }
        }
    }
}
