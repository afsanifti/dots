pragma ComponentBehavior: Bound
// Control panel: Material 3 Expressive, built from Frame_22.svg (292 x 320)
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: cpWin

    property bool open: false
    signal requestClose()

    // ---------- colors ----------
    property var palette: ({})
    function role(name, fallback) { return palette[name] || fallback }

    readonly property color cPrimary: role("primary", "#D0BCFE")
    readonly property color cOnPrimary: role("on_primary", "#381E72")
    readonly property color cContainer: role("primary_container", "#4F378B")
    readonly property color cOnContainer: role("on_primary_container", "#EADDFF")
    readonly property color cSurface: role("surface", "#1D1B20")
    readonly property color cOnSurface: role("on_surface", "#FFFFFF")
    readonly property color cTrack: Qt.alpha(cOnPrimary, 0.6)

    FileView {
        id: colorsFile
        path: Quickshell.env("HOME") + "/.config/waybar/colors.css"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const re = /@define-color\s+(\w+)\s+(#[0-9a-fA-F]{6})\s*;/g
            const text = colorsFile.text()
            const found = {}
            let m
            while ((m = re.exec(text)) !== null) found[m[1]] = m[2]
            cpWin.palette = found
            for (const n of ["primary", "on_primary", "primary_container",
                             "on_primary_container", "surface", "on_surface"])
                if (!found[n]) console.warn("colors.css is missing", n, "- using the design value")
        }
    }

    // Google Sans Flex: slant 0, width 105, grade 0, roundness 99
    function axes(w) { return ({ "slnt": 0, "wdth": 105, "wght": w, "GRAD": 0, "ROND": 99 }) }

    // ---------- state ----------
    property real brightness: 0.55
    property real volume: 0.55
    property bool volumeMuted: false
    property bool micMuted: false
    property bool wifiEnabled: true
    property string wifiSsid: "Disconnected"
    property bool btEnabled: true
    property bool powerSaver: false
    property bool caffeineActive: false
    property bool dndActive: false
    property bool powerMenuOpen: false
    property real appear: 0
    property real uiScale: 1.25

    visible: open || appear > 0.01
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-control-panel"

    onOpenChanged: {
        if (open) {
            powerMenuOpen = false
            refreshStates()
            card.forceActiveFocus()
            popOutAnim.stop()
            appearAnim.restart()
        } else {
            powerMenuOpen = false
            appearAnim.stop()
            popOutAnim.restart()
        }
    }

    NumberAnimation {
        id: appearAnim
        target: cpWin
        property: "appear"
        to: 1
        duration: 280
        easing.type: Easing.OutBack
        easing.overshoot: 1.3
    }

    NumberAnimation {
        id: popOutAnim
        target: cpWin
        property: "appear"
        to: 0
        duration: 180
        easing.type: Easing.InBack
        easing.overshoot: 1.1
    }

    Shortcut {
        sequence: "Escape"
        enabled: cpWin.open
        onActivated: cpWin.requestClose()
    }

    function refreshStates() {
        if (!stateProc.running) stateProc.running = true
    }

    readonly property string stateScript: `
b=$(brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d \x27%\x27)
echo "BRI=$b"
v=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null)
echo "VOL=$(echo "$v" | awk \x27{printf "%d", $2*100+0.5}\x27)"
echo "$v" | grep -q MUTED && echo VMUTE=1 || echo VMUTE=0
m=$(wpctl get-volume @DEFAULT_AUDIO_SOURCE@ 2>/dev/null)
echo "$m" | grep -q MUTED && echo MMUTE=1 || echo MMUTE=0
echo "WIFI_EN=$(nmcli radio wifi 2>/dev/null)"
echo "SSID=$(nmcli -t -f ACTIVE,SSID dev wifi 2>/dev/null | grep \x27^yes:\x27 | head -n1 | cut -d: -f2)"
echo "BT=$(bluetoothctl show 2>/dev/null | awk \x27/Powered:/ {print $2}\x27)"
echo "PP=$(powerprofilesctl get 2>/dev/null)"
pgrep -x hypridle >/dev/null && echo CAF=0 || echo CAF=1
`

    Process {
        id: stateProc
        command: ["sh", "-c", cpWin.stateScript]
        stdout: StdioCollector {
            onStreamFinished: {
                for (const line of text.trim().split("\n")) {
                    const val = line.slice(line.indexOf("=") + 1).trim()
                    if (line.startsWith("BRI=")) {
                        const v = parseInt(val, 10)
                        if (!isNaN(v)) cpWin.brightness = Math.max(0.02, Math.min(1, v / 100))
                    } else if (line.startsWith("VOL=")) {
                        const v = parseInt(val, 10)
                        if (!isNaN(v)) cpWin.volume = Math.max(0, Math.min(1, v / 100))
                    } else if (line.startsWith("VMUTE=")) cpWin.volumeMuted = val === "1"
                    else if (line.startsWith("MMUTE=")) cpWin.micMuted = val === "1"
                    else if (line.startsWith("WIFI_EN=")) cpWin.wifiEnabled = val !== "disabled"
                    else if (line.startsWith("SSID=")) cpWin.wifiSsid = val || "Offline"
                    else if (line.startsWith("BT=")) cpWin.btEnabled = val === "yes"
                    else if (line.startsWith("PP=")) cpWin.powerSaver = val === "power-saver"
                    else if (line.startsWith("CAF=")) cpWin.caffeineActive = val === "1"
                }
            }
        }
    }

    // ---------- reusable pieces ----------
    component Icon: Item {
        id: ic
        property real size: 20
        property bool filled: true
        property int wght: 500
        property alias text: glyph.text
        property alias color: glyph.color
        width: size
        height: size

        Text {
            id: glyph
            anchors.centerIn: parent
            scale: 1 / cpWin.uiScale
            renderType: Text.NativeRendering
            font.family: "Material Symbols Rounded"
            font.pixelSize: ic.size * cpWin.uiScale
            font.preferShaping: true
            font.hintingPreference: Font.PreferNoHinting
            font.variableAxes: ({ "FILL": ic.filled ? 1 : 0, "wght": ic.wght, "GRAD": 0,
                                  "opsz": Math.max(20, Math.min(48, ic.size)) })
        }
    }

    component Txt: Text {
        property int wght: 600
        property real size: 12
        font.family: "Google Sans Flex"
        font.pixelSize: size
        font.weight: wght >= 700 ? Font.Bold : (wght >= 600 ? Font.DemiBold : Font.Medium)
        font.variableAxes: cpWin.axes(wght)
        color: cpWin.cOnSurface
    }

    // fill | handle | track, 3px gaps, inner corners 2px, outer corners 8px
    component SliderRow: Item {
        id: sr
        property real value: 0.5
        property string iconName: "volume_up"
        signal dragged(real v)
        signal committed(real v)
        signal iconClicked()

        readonly property real gap: 3
        readonly property real handleW: 2
        readonly property real trackW: width - 32
        readonly property real usable: trackW - 2 * gap - handleW
        property bool dragging: false
        property real pending: 0
        property real shown: Math.max(0, Math.min(1, value))
        Behavior on shown {
            enabled: !sr.dragging
            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
        }
        readonly property real fillW: shown * usable

        height: 35

        Rectangle {
            visible: sr.fillW > 0.5
            y: 3
            width: sr.fillW
            height: 29
            color: cpWin.cPrimary
            topLeftRadius: 8; bottomLeftRadius: 8
            topRightRadius: 2; bottomRightRadius: 2
        }

        Rectangle {
            x: sr.fillW + sr.gap
            width: sr.handleW
            height: 35
            radius: 1
            color: cpWin.cPrimary
        }

        Rectangle {
            id: rest
            x: sr.fillW + 2 * sr.gap + sr.handleW
            y: 3
            width: Math.max(0, sr.usable - sr.fillW)
            height: 29
            color: cpWin.cTrack
            topLeftRadius: 2; bottomLeftRadius: 2
            topRightRadius: 8; bottomRightRadius: 8
            visible: width > 0.5

            Rectangle {
                visible: rest.width > 14
                x: rest.width - 8
                anchors.verticalCenter: parent.verticalCenter
                width: 4; height: 4; radius: 2
                color: cpWin.cOnContainer
            }
        }

        MouseArea {
            width: sr.trackW
            height: sr.height
            cursorShape: Qt.PointingHandCursor
            function ratio(mx) {
                return Math.max(0, Math.min(1, (mx - sr.gap - sr.handleW / 2) / sr.usable))
            }
            function move(mx) {
                const v = ratio(mx)
                sr.pending = v
                sr.dragged(v)
                if (!throttle.running) throttle.start()
            }
            onPressed: function(mouse) { sr.dragging = true; move(mouse.x) }
            onPositionChanged: function(mouse) { if (pressed) move(mouse.x) }
            onReleased: { sr.dragging = false; throttle.stop(); sr.committed(sr.pending) }
            onCanceled: sr.dragging = false
        }

        Timer {
            id: throttle
            interval: 80
            onTriggered: sr.committed(sr.pending)
        }

        Rectangle {
            x: sr.trackW + sr.gap
            y: 3
            width: 29; height: 29; radius: 14.5
            color: cpWin.cOnPrimary

            Icon {
                anchors.centerIn: parent
                size: 16
                text: sr.iconName
                color: cpWin.cPrimary
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: sr.iconClicked()
            }
        }
    }

    // ---------- window click-away ----------
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onPressed: cpWin.requestClose()
    }

    // ---------- card ----------
    Item {
        id: card
        focus: cpWin.open
        Keys.onEscapePressed: cpWin.requestClose()
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 48
        anchors.rightMargin: 12
        width: 292
        height: tileGrid.y + tileGrid.implicitHeight + 11
        transformOrigin: Item.TopRight
        scale: cpWin.uiScale * (0.92 + 0.08 * cpWin.appear)
        opacity: Math.max(0, Math.min(1, cpWin.appear * 1.6))

        readonly property real menuOffset: powerMenu.menuProgress > 0.001 ? (powerMenu.height + 5 * powerMenu.menuProgress) : 0

        // frosted surface: primary container 30% + black 20%
        Rectangle {
            anchors.fill: parent
            radius: 28
            color: Qt.alpha(cpWin.cContainer, 0.3)
        }
        Rectangle {
            anchors.fill: parent
            radius: 28
            color: Qt.rgba(0, 0, 0, 0.2)
        }

        // 1px border, surface to primary, top to bottom, 60% opacity
        Canvas {
            anchors.fill: parent
            property color c0: cpWin.cSurface
            property color c1: cpWin.cPrimary
            onC0Changed: requestPaint()
            onC1Changed: requestPaint()
            onPaint: {
                const ctx = getContext("2d")
                ctx.reset()
                const g = ctx.createLinearGradient(0, 0, 0, height)
                g.addColorStop(0, Qt.rgba(c0.r, c0.g, c0.b, 0.6))
                g.addColorStop(1, Qt.rgba(c1.r, c1.g, c1.b, 0.6))
                ctx.strokeStyle = g
                ctx.lineWidth = 1
                ctx.beginPath()
                ctx.roundedRect(0.5, 0.5, width - 1, height - 1, 27.5, 27.5)
                ctx.stroke()
            }
        }

        MouseArea {
            anchors.fill: parent
            onPressed: function(mouse) {
                cpWin.powerMenuOpen = false
                mouse.accepted = true
            }
        }

        // ----- power -----
        Row {
            id: powerBtn
            anchors.right: parent.right
            anchors.rightMargin: 9
            y: 30 - height / 2
            spacing: 4

            Icon {
                size: 17
                filled: false
                wght: 700
                text: "power_settings_new"
                color: cpWin.cPrimary
            }
            Icon {
                size: 15
                filled: false
                anchors.verticalCenter: parent.verticalCenter
                text: "keyboard_arrow_down"
                color: cpWin.cPrimary
                rotation: cpWin.powerMenuOpen ? 180 : 0
                Behavior on rotation { NumberAnimation { duration: 220; easing.type: Easing.OutBack } }
            }
        }
        MouseArea {
            x: powerBtn.x - 4; y: powerBtn.y - 4
            width: powerBtn.width + 8; height: powerBtn.height + 8
            cursorShape: Qt.PointingHandCursor
            onClicked: cpWin.powerMenuOpen = !cpWin.powerMenuOpen
        }

        // ----- power menu (Material 3 Expressive segmented list) -----
        Item {
            id: powerMenu
            property real menuProgress: cpWin.powerMenuOpen ? 1 : 0
            Behavior on menuProgress {
                NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
            }

            x: 12
            y: 52
            width: 268
            height: menuCol.implicitHeight * menuProgress
            visible: menuProgress > 0.001
            opacity: Math.min(1, menuProgress * 1.4)
            clip: true

            Column {
                id: menuCol
                width: parent.width
                spacing: 2

                Repeater {
                    model: [
                        { label: "Shutdown", icon: "power_settings_new", cmd: ["systemctl", "poweroff"] },
                        { label: "Restart", icon: "restart_alt", cmd: ["systemctl", "reboot"] },
                        { label: "Lock", icon: "lock", cmd: ["loginctl", "lock-session"] }
                    ]
                    delegate: Rectangle {
                        id: segItem
                        required property int index
                        required property var modelData

                        readonly property bool isFirst: index === 0
                        readonly property bool isLast: index === 2
                        property real outerR: itemMouse.pressed ? 12 : 20
                        readonly property real innerR: 4

                        Behavior on outerR {
                            NumberAnimation { duration: 180; easing.type: Easing.OutBack; easing.overshoot: 1.5 }
                        }

                        width: parent.width
                        height: 48
                        color: cpWin.cTrack
                        topLeftRadius: isFirst ? outerR : innerR
                        topRightRadius: isFirst ? outerR : innerR
                        bottomLeftRadius: isLast ? outerR : innerR
                        bottomRightRadius: isLast ? outerR : innerR

                        Rectangle {
                            anchors.fill: parent
                            color: cpWin.cPrimary
                            opacity: itemMouse.pressed ? 0.16 : (itemMouse.containsMouse ? 0.08 : 0)
                            topLeftRadius: segItem.topLeftRadius
                            topRightRadius: segItem.topRightRadius
                            bottomLeftRadius: segItem.bottomLeftRadius
                            bottomRightRadius: segItem.bottomRightRadius
                            Behavior on opacity { NumberAnimation { duration: 120 } }
                        }

                        Icon {
                            x: 16
                            anchors.verticalCenter: parent.verticalCenter
                            size: 20
                            filled: false
                            text: segItem.modelData.icon
                            color: cpWin.cPrimary
                        }

                        Txt {
                            x: 48
                            anchors.verticalCenter: parent.verticalCenter
                            text: segItem.modelData.label
                            size: 12
                            wght: 600
                            color: cpWin.cPrimary
                        }

                        MouseArea {
                            id: itemMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                cpWin.requestClose()
                                Quickshell.execDetached(segItem.modelData.cmd)
                            }
                        }
                    }
                }
            }
        }

        // ----- sliders -----
        SliderRow {
            x: 12; y: 56 + card.menuOffset
            width: 268
            value: cpWin.brightness
            iconName: cpWin.brightness > 0.5 ? "brightness_high" : "brightness_medium"
            onDragged: v => cpWin.brightness = v
            onCommitted: v => Quickshell.execDetached(
                ["brightnessctl", "set", Math.round(Math.max(0.02, v) * 100) + "%"])
            onIconClicked: {
                cpWin.brightness = cpWin.brightness > 0.5 ? 0.25 : 0.85
                Quickshell.execDetached(["brightnessctl", "set", Math.round(cpWin.brightness * 100) + "%"])
            }
        }

        SliderRow {
            x: 12; y: 99 + card.menuOffset
            width: 268
            value: cpWin.volumeMuted ? 0 : cpWin.volume
            iconName: cpWin.volumeMuted || cpWin.volume === 0 ? "volume_off" : "volume_up"
            onDragged: v => { cpWin.volume = v; cpWin.volumeMuted = false }
            onCommitted: v => {
                Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "0"])
                Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", v.toFixed(2)])
            }
            onIconClicked: {
                cpWin.volumeMuted = !cpWin.volumeMuted
                Quickshell.execDetached(["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"])
            }
        }

        // ----- quick settings grid (QsButton & TileGrid live in separate files) -----
        TileGrid {
            id: tileGrid
            x: 10
            y: 143 + card.menuOffset
            width: 272
            cPrimary: cpWin.cPrimary
            cOnPrimary: cpWin.cOnPrimary
            cOnSurface: cpWin.cOnSurface
            cTrack: cpWin.cTrack
            uiScale: cpWin.uiScale
            onCloseRequested: cpWin.requestClose()

            // Row 1: 2 wide badge buttons (span 2 + span 2)
            QsButton {
                span: 2
                badge: true
                icon: "wifi"
                iconOff: "wifi_off"
                label: "Wi-Fi"
                sublabel: cpWin.wifiEnabled ? cpWin.wifiSsid : "Off"
                active: cpWin.wifiEnabled
                cmdOn: ["nmcli", "radio", "wifi", "on"]
                cmdOff: ["nmcli", "radio", "wifi", "off"]
                onTriggered: cpWin.wifiEnabled = !cpWin.wifiEnabled
            }

            QsButton {
                span: 2
                badge: true
                icon: "bluetooth"
                iconOff: "bluetooth_disabled"
                label: "Bluetooth"
                active: cpWin.btEnabled
                cmdOn: ["bluetoothctl", "power", "on"]
                cmdOff: ["bluetoothctl", "power", "off"]
                onTriggered: cpWin.btEnabled = !cpWin.btEnabled
            }

            // Row 2: 2 wide full-pill buttons (span 2 + span 2)
            QsButton {
                span: 2
                icon: "battery_saver"
                label: "Battery saver"
                active: cpWin.powerSaver
                cmdOn: ["powerprofilesctl", "set", "power-saver"]
                cmdOff: ["powerprofilesctl", "set", "balanced"]
                onTriggered: cpWin.powerSaver = !cpWin.powerSaver
            }

            QsButton {
                span: 2
                icon: "local_cafe"
                label: "Caffeine"
                active: cpWin.caffeineActive
                cmdOn: ["pkill", "-x", "hypridle"]
                cmdOff: ["hypridle"]
                onTriggered: cpWin.caffeineActive = !cpWin.caffeineActive
            }

            // Row 3: 1 small + 1 wide + 1 small (span 1 + span 2 + span 1)
            QsButton {
                span: 1
                icon: "mic"
                iconOff: "mic_off"
                active: !cpWin.micMuted
                cmd: ["wpctl", "set-mute", "@DEFAULT_AUDIO_SOURCE@", "toggle"]
                onTriggered: cpWin.micMuted = !cpWin.micMuted
            }

            QsButton {
                span: 2
                icon: "do_not_disturb_on"
                label: "Mode"
                sublabel: "Do not disturb"
                active: cpWin.dndActive
                onTriggered: cpWin.dndActive = !cpWin.dndActive
            }

            QsButton {
                span: 1
                icon: "volume_up"
                iconOff: "volume_off"
                active: !cpWin.volumeMuted
                cmd: ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]
                onTriggered: cpWin.volumeMuted = !cpWin.volumeMuted
            }
        }
    }
}
