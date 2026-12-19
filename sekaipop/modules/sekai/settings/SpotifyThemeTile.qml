import QtQuick
import Quickshell
import qs.modules.common
import qs.modules.common.widgets

// One Spotify theme in the picker: its preview picture (like a wallpaper in the wallpaper
// picker) with the name under it. The one in use has the accent ring and a tick; the one
// being applied dims and shows a spinner-ish "...".
//
//   SpotifyThemeTile { name: "Sleek"; preview: "/path/pic.png"; selected: true; onClicked: ... }
Item {
    id: root

    readonly property var mt: Theme.of(QsWindow.window)

    property string name: ""
    property string preview: ""
    property bool selected: false
    property bool busy: false
    property bool enabled: true

    signal clicked()

    width: 220
    height: 150 + 8 + label.implicitHeight

    Rectangle {
        id: frame
        width: root.width
        height: 150
        radius: 18
        color: mt.pSurface
        border.width: root.selected ? 4 : 2
        border.color: root.selected ? mt.attributeColors[0] : mt.colBorder
        scale: area.pressed ? 0.97 : (area.containsMouse && root.enabled ? 1.02 : 1)
        Behavior on scale { NumberAnimation { duration: 90 } }

        RoundClip {
            anchors.fill: parent
            anchors.margins: frame.border.width
            radii: [frame.radius - 2, frame.radius - 2, frame.radius - 2, frame.radius - 2]

            Image {
                anchors.fill: parent
                visible: root.preview !== ""
                source: root.preview !== "" ? "file://" + root.preview : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                sourceSize.width: 440
                opacity: root.busy ? 0.45 : 1
            }

            // No picture shipped with this theme: its name, big.
            Text {
                anchors.centerIn: parent
                visible: root.preview === ""
                text: root.name
                color: mt.pInkSub
                font.family: mt.fontFamily
                font.pixelSize: 24
                font.weight: Font.ExtraBold
            }

            Text {
                anchors.centerIn: parent
                visible: root.busy
                text: "..."
                color: mt.pInk
                font.family: mt.fontFamily
                font.pixelSize: 40
                font.weight: Font.ExtraBold
            }
        }

        Rectangle {
            visible: root.selected
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 8
            width: 28
            height: 28
            radius: 14
            color: mt.attributeColors[0]
            border.width: 2
            border.color: mt.colBorder

            MaterialIcon {
                anchors.centerIn: parent
                name: "check"
                size: 20
                color: "#ffffff"
            }
        }
    }

    Text {
        id: label
        y: 150 + 8
        width: root.width
        text: root.name
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
        color: mt.pInk
        font.family: mt.fontFamily
        font.pixelSize: 17
        font.weight: Font.ExtraBold
        font.styleName: mt.fontStyleBold
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
