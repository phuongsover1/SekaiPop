import QtQuick
import Quickshell
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

// Pure UI: Status_Bar.qml feeds this the two temperatures from TempSource.qml.
// The same shape as ResourceIndicator.qml: CPU and GPU badges (icon + number)
// inside one Pill. A sensor that is missing (-1) hides its badge; with neither
// the whole module takes no room. Click opens TempPopup.qml.
Item {
    id: root

    // This monitor's theme: Theme.of() gives the shell's own unless the monitor has one.
    readonly property var mt: Theme.of(QsWindow.window)

    property int cpuTemp: -1
    property int gpuTemp: -1
    readonly property bool hasCpu: cpuTemp >= 0
    readonly property bool hasGpu: gpuTemp >= 0

    // True on a standing bar (left / right edge): the two figures stack,
    // each one an icon over its number.
    property bool vertical: false

    // Which edge the bar is on, so the hover tag opens towards the screen.
    property string barPosition: "top"

    signal clicked()

    // What the hover tag says.
    readonly property string tipText: (root.hasCpu ? "CPU " + root.cpuTemp + "\u00b0C" : "")
        + (root.hasCpu && root.hasGpu ? " \u00b7 " : "") + (root.hasGpu ? "GPU " + root.gpuTemp + "\u00b0C" : "")

    // Hot enough to flag: the glyph turns red.
    readonly property bool cpuHot: cpuTemp >= 85
    readonly property bool gpuHot: gpuTemp >= 85

    readonly property string cpuGlyphName: "memory"
    readonly property string gpuGlyphName: "developer_board"

    visible: hasCpu || hasGpu
    implicitWidth: visible ? pill.implicitWidth : 0
    implicitHeight: visible ? pill.implicitHeight : 0

    Pill {
        id: pill
        anchors.fill: parent
        cornerRadius: mt.radiusBadge
        fillColor: mt.chipFill
        pressed: area.pressed
        ringWidth: 6   // the bar's pills all share the Utility pill's ring (it was 8 when lying flat)
        implicitWidth: root.vertical ? pill.barVWidth : row.implicitWidth + (pill.capsule ? 20 : 24)
        implicitHeight: root.vertical
            ? vcol.implicitHeight + (pill.capsule ? 4 : 2 * ringWidth) + 12 + mt.shadowOffset
            : mt.pillHeight + mt.shadowOffset

        // Standing bar version: CPU, then RAM, each an icon over its number.
        Column {
            id: vcol
            visible: root.vertical
            anchors.centerIn: parent
            spacing: 6

            Column {
                visible: root.hasCpu
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 1
                MaterialIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    name: root.cpuGlyphName
                    size: 18
                    color: root.cpuHot ? "#e0575b" : mt.chipInk
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.cpuTemp + "\u00b0"
                    color: mt.chipInk
                    font.family: mt.fontFamily
                    font.pixelSize: mt.fontSizeInfo
                    font.weight: Font.ExtraBold
                    font.styleName: mt.fontStyleBold
                }
            }

            Column {
                visible: root.hasGpu
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 1
                MaterialIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    name: root.gpuGlyphName
                    size: 18
                    color: root.gpuHot ? "#e0575b" : mt.chipInk
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.gpuTemp + "\u00b0"
                    color: mt.chipInk
                    font.family: mt.fontFamily
                    font.pixelSize: mt.fontSizeInfo
                    font.weight: Font.ExtraBold
                    font.styleName: mt.fontStyleBold
                }
            }
        }

        RowLayout {
            id: row
            visible: !root.vertical
            anchors.centerIn: parent
            spacing: 10

            RowLayout {
                visible: root.hasCpu
                spacing: 5
                MaterialIcon {
                    Layout.alignment: Qt.AlignVCenter
                    name: root.cpuGlyphName
                    size: 18
                    color: root.cpuHot ? "#e0575b" : mt.chipInk
                }
                Text {
                    text: root.cpuTemp + "\u00b0"
                    color: mt.chipInk
                    font.family: mt.fontFamily
                    font.pixelSize: mt.fontSizeInfo
                    font.weight: Font.ExtraBold
                    font.styleName: mt.fontStyleBold
                }
            }

            RowLayout {
                visible: root.hasGpu
                spacing: 5
                MaterialIcon {
                    Layout.alignment: Qt.AlignVCenter
                    name: root.gpuGlyphName
                    size: 18
                    color: root.gpuHot ? "#e0575b" : mt.chipInk
                }
                Text {
                    text: root.gpuTemp + "\u00b0"
                    color: mt.chipInk
                    font.family: mt.fontFamily
                    font.pixelSize: mt.fontSizeInfo
                    font.weight: Font.ExtraBold
                    font.styleName: mt.fontStyleBold
                }
            }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    // The hover tag (BarTip.qml): what the popup behind the click would tell you, at a glance.
    BarTip {
        shown: area.containsMouse
        pressed: area.pressed
        text: root.tipText
        barPosition: root.barPosition
    }
}
