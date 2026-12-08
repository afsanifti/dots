// Right-side status indicators: Mic mute, Wi-Fi, white battery + green bolt, and bun.svg
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: statusRow

    signal bunClicked()
    property bool wifiConnected: true
    property int wifiSignal: 100
    property int batteryPercent: 100
    property bool batteryCharging: false
    property bool hasBattery: true
    property bool chargePending: false
    property bool micMuted: false

    readonly property color accentColor: Theme.surfaceTint.a > 0 ? Theme.surfaceTint : "#d4b5ea"
    readonly property color chargingColor: "#39ff88"
    readonly property color bunColor: Theme.tertiary.a > 0 ? Theme.tertiary : "#eab8c8"
    property int svgRevision: 0
    onBunColorChanged: svgRevision += 1
    onBatteryChargingChanged: svgRevision += 1

    readonly property string wifiGlyph: statusRow.wifiConnected ? "android_wifi_3_bar" : "wifi_off"
    readonly property real wifiOpacity: {
        if (!statusRow.wifiConnected) return 0.4
        return 0.45 + 0.55 * (Math.max(0, Math.min(100, statusRow.wifiSignal)) / 100.0)
    }

    Component.onCompleted: {
        statusRow.refreshCharging()
        statusRow.refreshFullStatus()
        statusRow.refreshMicMute()
    }

    implicitWidth: row.implicitWidth
    implicitHeight: 32

    function refreshMicMute() {
        if (!micProc.running) micProc.running = true
    }

    function refreshCharging() {
        if (!chargeProc.running) {
            chargeProc.running = true
        } else {
            statusRow.chargePending = true
        }
    }

    function refreshFullStatus() {
        if (!pollProc.running) pollProc.running = true
    }

    function applyMicMute(raw) {
        const out = raw.trim().toLowerCase()
        if (out.includes("muted") && !out.includes("unmuted")) {
            statusRow.micMuted = true
        } else if (out.includes("yes") || out === "true" || out === "1") {
            statusRow.micMuted = true
        } else if (out.length > 0) {
            statusRow.micMuted = false
        }
    }

    function applyChargingStatus(raw) {
        const st = raw.trim().toLowerCase()
        if (st.length > 0) {
            statusRow.batteryCharging = (st === "charging" || st === "full")
        }
        if (statusRow.chargePending) {
            statusRow.chargePending = false
            if (!chargeProc.running) chargeProc.running = true
        }
    }

    function applyFullStatus(raw) {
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
        id: micProc
        command: ["pactl", "get-source-mute", "@DEFAULT_SOURCE@"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: statusRow.applyMicMute(text)
        }
    }

    Process {
        id: udevWatchProc
        command: ["udevadm", "monitor", "--subsystem-match=power_supply"]
        running: true
        stdout: SplitParser {
            onRead: function(line) {
                if (line.trim().length > 0) {
                    statusRow.refreshCharging()
                    chargeFollowupTimer.restart()
                }
            }
        }
    }

    Process {
        id: chargeProc
        command: [
            "sh", "-c",
            "for f in /sys/class/power_supply/ACAD/online /sys/class/power_supply/ucsi-source-psy-USBC000:*/online /sys/class/power_supply/*/online; do " +
              "[ -r \"$f\" ] && [ \"$(cat \"$f\" 2>/dev/null)\" = \"1\" ] && { printf \"Charging\"; exit 0; }; " +
            "done; " +
            "st=$(cat /sys/class/power_supply/BAT1/status /sys/class/power_supply/BAT*/status 2>/dev/null | head -n 1); " +
            "case \"$st\" in Charging|Full) printf \"Charging\"; exit 0 ;; esac; " +
            "printf \"%s\" \"${st:-Discharging}\""
        ]
        running: true
        stdout: StdioCollector {
            onStreamFinished: statusRow.applyChargingStatus(text)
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
              "q=$(awk \x27NR==3 {gsub(/\./,\"\",$3); print int($3)}\x27 /proc/net/wireless 2>/dev/null); " +
              "[ -n \"$q\" ] && [ \"$q\" -gt 0 ] && sig=$(( q * 100 / 70 )); " +
            "fi; " +
            "[ \"$sig\" -gt 100 ] && sig=100; [ \"$sig\" -lt 0 ] && sig=0; " +
            "echo \"WIFI=$w\"; echo \"WIFI_SIG=$sig\"; " +
            "bp=0; cap=\"\"; st=\"\"; for b in /sys/class/power_supply/BAT1 /sys/class/power_supply/BAT*; do [ -d \"$b\" ] || continue; bp=1; [ -f \"$b/capacity\" ] && cap=$(cat \"$b/capacity\"); [ -f \"$b/status\" ] && st=$(cat \"$b/status\"); break; done; " +
            "echo \"BAT_PRESENT=$bp\"; echo \"BAT_CAP=${cap:-100}\"; echo \"BAT_STAT=${st:-Discharging}\""
        ]
        running: true
        stdout: StdioCollector {
            onStreamFinished: statusRow.applyFullStatus(text)
        }
    }

    Timer {
        id: micPollTimer
        interval: 1000
        running: true
        repeat: true
        onTriggered: statusRow.refreshMicMute()
    }

    Timer {
        id: chargeFollowupTimer
        interval: 1500
        running: false
        repeat: false
        onTriggered: statusRow.refreshCharging()
    }

    Timer {
        interval: 15000
        running: true
        repeat: true
        onTriggered: {
            statusRow.refreshCharging()
            statusRow.refreshFullStatus()
        }
    }

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: 14

        // 0. Microphone muted symbol
        Text {
            visible: statusRow.micMuted
            anchors.verticalCenter: parent.verticalCenter
            text: "mic_off"
            color: "#ffffff"
            font.family: "Material Symbols Rounded"
            font.preferShaping: true
            font.pixelSize: 16
            font.variableAxes: ({ "FILL": 1, "wght": 500, "GRAD": 0, "opsz": 24 })
        }

        Text {
            visible: statusRow.micMuted
            anchors.verticalCenter: parent.verticalCenter
            text: "•"
            color: "#ffffff"
            opacity: 0.7
            font.family: "Google Sans Flex"
            font.pixelSize: 12
        }

        // 1. Material Symbols Wi-Fi glyph with signal-driven opacity
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: statusRow.wifiGlyph
            color: "#ffffff"
            opacity: statusRow.wifiOpacity
            font.family: "Material Symbols Rounded"
            font.pixelSize: 22
            font.variableAxes: ({ "FILL": 1, "wght": 500, "GRAD": 0, "opsz": 24 })
        }

        // 2. White battery icon + green bolt.svg when charging
        Row {
            visible: statusRow.hasBattery
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Item {
                width: 36
                height: 22
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    anchors.centerIn: parent
                    text: "\uf304"
                    color: "#ffffff"
                    font.family: "Material Symbols Rounded"
                    font.pixelSize: 31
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

            Item {
                visible: statusRow.batteryCharging
                width: 14
                height: 16
                anchors.verticalCenter: parent.verticalCenter

                Image {
                    id: boltImg
                    anchors.fill: parent
                    cache: false
                    source: "file://" + Quickshell.env("HOME") + "/.config/quickshell/assets/bolt-charging.svg?v=" + statusRow.svgRevision
                    sourceSize: Qt.size(32, 32)
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                }

                ColorOverlayCompat {
                    anchors.fill: boltImg
                    target: boltImg
                    color: statusRow.chargingColor
                    visible: boltImg.status === Image.Ready
                }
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
                cache: false
                source: "file://" + Quickshell.env("HOME") + "/.config/quickshell/assets/bun-tertiary.svg?v=" + statusRow.svgRevision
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

            MouseArea {
                anchors.fill: parent
                anchors.margins: -4
                cursorShape: Qt.PointingHandCursor
                onClicked: statusRow.bunClicked()
            }
        }
    }
}
