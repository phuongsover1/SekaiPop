import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// The card that drops down from TempIndicator.qml: ResourcePopup.qml's look with
// temperatures in place of loads. Two LoadPlates (CPU, GPU) with sticker
// numerals in °C, and under them one LoadGauge each, ten slanted segments over
// 0 to 100 °C with a judgement stamp (COOL / WARM / HOT / SCALD / DANGER).
// A plate wears the colour of the heat: the accent gradient while it is cool,
// then yellow, pink and red-pink. At DANGER (85 °C, where the bar's glyph turns
// red) the gauge shakes once. A sensor the machine does not have shows "--".
// Bar.qml feeds it the two temperatures from TempSource.qml; the frame, focus
// grab, pop-in and swallow come from SekaiPopup.qml.
SekaiPopup {
    id: root

    // °C, -1 = no sensor
    property int cpuTemp: -1
    property int gpuTemp: -1

    readonly property int pad: 16
    readonly property int innerW: 304
    readonly property real halfW: (root.innerW - 10) / 2

    contentWidth: root.innerW + 2 * root.pad
    contentHeight: stack.implicitHeight + 2 * root.pad - 2

    // 0 COOL  1 WARM  2 HOT  3 SCALD  4 DANGER
    function tierOf(t) {
        if (t >= 85) return 4
        if (t >= 75) return 3
        if (t >= 60) return 2
        if (t >= 45) return 1
        return 0
    }

    readonly property var words: ["COOL", "WARM", "HOT", "SCALD", "DANGER"]
    readonly property var tierFill: [mt.accentMint, mt.accentMint, "#FFE066", "#FF9ECB", "#e0575b"]

    readonly property int cpuTier: root.tierOf(root.cpuTemp)
    readonly property int gpuTier: root.tierOf(root.gpuTemp)
    readonly property bool cpuHot: root.cpuTemp >= 0 && root.cpuTier === 4
    readonly property bool gpuHot: root.gpuTemp >= 0 && root.gpuTier === 4

    function plateTop(tier) {
        return tier <= 1 ? mt.accentMint : Qt.lighter(root.tierFill[tier], 1.16)
    }

    function plateBottom(tier) {
        return tier <= 1 ? mt.accentCyan : root.tierFill[tier]
    }

    function plateInkFor(tier) {
        return tier === 4 ? mt.textWhite : mt.colBorder
    }

    property real fillWave: 1
    property real shakeX: 0

    NumberAnimation {
        id: fillAnim
        target: root
        property: "fillWave"
        from: 0
        to: 1
        duration: 650
    }

    SequentialAnimation {
        id: shakeAnim
        NumberAnimation { target: root; property: "shakeX"; to: -6; duration: 50 }
        NumberAnimation { target: root; property: "shakeX"; to: 6; duration: 70 }
        NumberAnimation { target: root; property: "shakeX"; to: -4; duration: 60 }
        NumberAnimation { target: root; property: "shakeX"; to: 3; duration: 50 }
        NumberAnimation { target: root; property: "shakeX"; to: 0; duration: 60 }
    }

    onOpenChanged: {
        if (open && root.reveal < 0.35) {
            fillAnim.restart()
            if (root.cpuHot || root.gpuHot)
                shakeAnim.restart()
        }
    }

    Column {
        id: stack
        x: root.pad
        y: root.pad - 2
        width: root.innerW
        spacing: 10

        Row {
            width: root.innerW
            spacing: 10

            LoadPlate {
                width: root.halfW
                label: "CPU"
                glyph: "memory"
                pct: Math.max(0, root.cpuTemp)
                unit: "\u00b0C"
                valueText: root.cpuTemp < 0 ? "--" : ""
                colorTop: root.plateTop(root.cpuTier)
                colorBottom: root.plateBottom(root.cpuTier)
                ink: root.plateInkFor(root.cpuTier)
            }

            LoadPlate {
                width: root.halfW
                label: "GPU"
                glyph: "developer_board"
                pct: Math.max(0, root.gpuTemp)
                unit: "\u00b0C"
                valueText: root.gpuTemp < 0 ? "--" : ""
                colorTop: root.plateTop(root.gpuTier)
                colorBottom: root.plateBottom(root.gpuTier)
                ink: root.plateInkFor(root.gpuTier)
            }
        }

        LoadGauge {
            width: root.innerW
            title: "Processor"
            pct: Math.min(100, Math.max(0, root.cpuTemp))
            word: root.cpuTemp < 0 ? "N/A" : root.words[root.cpuTier]
            tint: root.tierFill[root.cpuTier]
            plain: root.cpuTier >= 2
            hot: root.cpuHot
            wave: root.fillWave
            shake: root.cpuHot ? root.shakeX : 0
        }

        LoadGauge {
            width: root.innerW
            title: "Graphics"
            pct: Math.min(100, Math.max(0, root.gpuTemp))
            word: root.gpuTemp < 0 ? "N/A" : root.words[root.gpuTier]
            tint: root.tierFill[root.gpuTier]
            plain: root.gpuTier >= 2
            hot: root.gpuHot
            wave: root.fillWave
            shake: root.gpuHot ? root.shakeX : 0
        }
    }
}
