// Right-side status indicators: larger Wi-Fi & battery glyphs plus tertiary bun.svg
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: statusRow

    property bool wifiConnected: true
    property int wifiSignal: 100
    property int batteryPercent: 100
    property bool batteryCharging: false
    property bool hasBattery: true

    readonly property color accentColor: Theme.surfaceTint.a > 0 ? Theme.surfaceTint : "#d4b5ea"
    readonly property color bunColor: Theme.tertiary.a > 0 ? Theme.tertiary : "#eab8c8"

    readonly property string wifiGlyph: {
        if (!statusRow.wifiConnected) return "\ue1da"
        if (statusRow.wifiSignal >= 75) return "\ue1d8"
        if (statusRow.wifiSignal >= 50) return "\uebe1"
        if (statusRow.wifiSignal >= 25) return "\uebd6"
        if (statusRow.wifiSignal > 0) return "\uebe4"
        return "\uf0b0"
    }

    implicitWidth: row.implicitWidth
    implicitHeight: 32

    function refreshStatus() {
        if (!pollProc.running) pollProc.running = true
    }

    function applyStatus(raw) {
        const lines = raw.trim().split("\n")
        for (const line of lines) {
            if (line.startsWith("WIFI=")) {
                statusRow.wifiConnected = (line.slice(5).trim() === "1")
            } else if (line.startsWith("WIFI_SIG=")) {
                const s = parseInt(line.slice(9).trim(), 10)
                if (!isNaN(s)) statusRow.wifiSignal = Math.max(0, Math.min(100, s))
            } else if (line.startsWith("BAT_CAP=")) {
                const v = parseInt(line.slice(8).trim(), 10)
                if (!isNaN(v)) {
                    statusRow.batteryPercent = Math.max(0, Math.min(100, v))
                    statusRow.hasBattery = true
                }
            } else if (line.startsWith("BAT_PRESENT=")) {
                statusRow.hasBattery = (line.slice(12).trim() === "1")
            } else if (line.startsWith("BAT_STAT=")) {
                const st = line.slice(9).trim().toLowerCase()
                statusRow.batteryCharging = (st === "charging" || st === "full")
            }
        }
    }

    Process {
        id: pollProc
        command: [
            "sh", "-c",
            "w=0; sig=100; " +
            "if command -v nmcli >/dev/null 2>&1; then " +
              "active_line=$(nmcli -t -f ACTIVE,SIGNAL dev wifi 2>/dev/null | grep \"^yes:\" | head -n1); " +
              "if [ -n \"$active_line\" ]; then w=1; sig=${active_line#yes:}; " +
              "elif nmcli -t -f TYPE,STATE dev 2>/dev/null | grep -q \"^wifi:connected\"; then w=1; fi; " +
            "fi; " +
            "if [ \"$w\" -eq 0 ] && [ -d /sys/class/net ]; then " +
              "for d in /sys/class/net/wl*; do [ -f \"$d/operstate\" ] && [ \"$(cat \"$d/operstate\")\" = \"up\" ] && w=1; done; " +
            "fi; " +
            "if [ \"$w\" -eq 1 ] && [ -r /proc/net/wireless ]; then " +
              "q=$(awk 'NR==3 {gsub(/\./,\"\",$3); print int($3)}' /proc/net/wireless 2>/dev/null); " +
"[ -n \"$q\" ] && [ \"$q\" -gt 0 ] && sig=$(( q * 100 / 70 )); " +
"fi; " +
"[ \"$sig\" -gt 100 ] && sig=100; [ \"$sig\" -lt 0 ] && sig=0; " +
"echo \"WIFI=$w\"; echo \"WIFI_SIG=$sig\"; " +
"bp=0; cap=\"\"; st=\"\"; for b in /sys/class/power_supply/BAT*; do [ -d \"$b\" ] || continue; bp=1; [ -f \"$b/capacity\" ] && cap=$(cat \"$b/capacity\"); [ -f \"$b/status\" ] && st=$(cat \"$b/status\"); break; done; " +
"echo \"BAT_PRESENT=$bp\"; echo \"BAT_CAP=${cap:-100}\"; echo \"BAT_STAT=${st:-Discharging}\""
]
running: true
stdout: StdioCollector {
onStreamFinished: statusRow.applyStatus(text)
}
}

Timer {
interval: 10000
running: true
repeat: true
onTriggered: statusRow.refreshStatus()
}

Row {
id: row
anchors.verticalCenter: parent.verticalCenter
spacing: 14

// 1. Larger Material Symbols Wi-Fi glyph
Text {
anchors.verticalCenter: parent.verticalCenter
text: statusRow.wifiGlyph
color: statusRow.wifiConnected ? statusRow.accentColor : Qt.alpha(statusRow.accentColor, 0.4)
font.family: "Material Symbols Rounded"
font.pixelSize: 22
font.variableAxes: ({ "FILL": 1, "wght": 500, "GRAD": 0, "opsz": 24 })
}

// 2. Larger Material Symbols battery_android_full with percentage overlay
Item {
visible: statusRow.hasBattery
width: 36
height: 22
anchors.verticalCenter: parent.verticalCenter

Text {
anchors.centerIn: parent
text: "\uf304"
color: statusRow.accentColor
font.family: "Material Symbols Rounded"
font.pixelSize: 27
font.variableAxes: ({ "FILL": 1, "wght": 600, "GRAD": 0, "opsz": 24 })
}

Text {
anchors.centerIn: parent
anchors.horizontalCenterOffset: -2
text: String(statusRow.batteryPercent)
color: Theme.surfaceHighest.a > 0 ? Theme.surfaceHighest : "#1b1420"
font.family: "Google Sans Flex"
font.pixelSize: 10
font.weight: Font.Bold
font.variableAxes: ({ "wdth": 100, "wght": 700, "ROND": 99 })
}
}

// 3. bun.svg tinted with Theme.tertiary
Item {
width: 22
height: 22
anchors.verticalCenter: parent.verticalCenter

Image {
id: bunImg
anchors.fill: parent
source: "file://" + Quickshell.env("HOME") + "/.config/quickshell/assets/bun-tertiary.svg"
sourceSize: Qt.size(44, 44)
fillMode: Image.PreserveAspectFit
smooth: true
}

ColorOverlayCompat {
anchors.fill: bunImg
target: bunImg
color: statusRow.bunColor
visible: bunImg.status === Image.Ready
}
}
}
}
