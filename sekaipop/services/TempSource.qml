import Quickshell
import Quickshell.Io
import QtQuick
import qs.modules.common

// The system side of the CPU & GPU temperature indicator (TempIndicator.qml).
// Runs scripts/system/temps.sh every 5 s while something shows the figures.
//
//   cpuTemp / gpuTemp   whole °C, or -1 when there is no sensor
//
// Every Bar.qml has its own copy, like ResourceSource.
Scope {
    id: root

    property int cpuTemp: -1
    property int gpuTemp: -1

    // False stops the polling (Bar.qml turns it off while the module is not on this bar).
    property bool wanted: true

    Process {
        id: proc
        command: ["sh", Directories.script("system/temps.sh")]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split(/\s+/)
                const num = s => /^\d+$/.test(s) ? Number(s) : -1
                root.cpuTemp = num(p[0] ?? "")
                root.gpuTemp = num(p[1] ?? "")
            }
        }
    }

    Timer {
        interval: 5000
        running: root.wanted
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!proc.running) proc.running = true
    }
}
