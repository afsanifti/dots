pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: overviewWin

    property bool open: false
    property int activeWorkspace: 1
    property var occupiedMap: ({})
    property var palette: ({})
    property int paletteRevision: 0
    readonly property bool keepAlive: open || closeTimer.running

    signal requestClose()

    function reloadPalette() {
        colorsFile.reload()
    }

    onOpenChanged: {
        if (open) {
            closeTimer.stop()
            reloadPalette()
        } else {
            closeTimer.restart()
        }
    }

    Timer {
        id: closeTimer
        interval: 230
        repeat: false
    }

    Component.onCompleted: reloadPalette()

    function pick(name) { return (overviewWin.paletteRevision >= 0 && overviewWin.palette[name]) ? overviewWin.palette[name] : "transparent" }

    readonly property color surfaceTint: {
        const _ = overviewWin.paletteRevision
        return overviewWin.palette["surface_tint"] || "#ffb1c3"
    }
    readonly property color onSurface: {
        const _ = overviewWin.paletteRevision
        return overviewWin.palette["on_surface"] || "#efdee1"
    }
    readonly property color onSecondary: {
        const _ = overviewWin.paletteRevision
        return overviewWin.palette["on_secondary"] || "transparent"
    }
    readonly property color surfaceContainerLow: {
        const _ = overviewWin.paletteRevision
        return overviewWin.palette["surface_container_low"]
            || (onSecondary.a > 0 ? Qt.darker(onSecondary, 1.75) : "#22191b")
    }
    readonly property color surfaceContainer: {
        const _ = overviewWin.paletteRevision
        return overviewWin.palette["surface_container"]
            || (onSecondary.a > 0 ? Qt.darker(onSecondary, 1.55) : "#261d1f")
    }
    readonly property color surfaceLowest: {
        const _ = overviewWin.paletteRevision
        return overviewWin.palette["surface_container_lowest"]
            || (onSecondary.a > 0 ? Qt.darker(onSecondary, 2.1) : "#140c0e")
    }
    readonly property color darkBase: Qt.darker(surfaceLowest, 1.15)
    readonly property color tileBase: {
        const _ = overviewWin.paletteRevision
        return overviewWin.palette["surface_container_highest"]
            || (onSecondary.a > 0 ? onSecondary : "#3c3234")
    }

    readonly property var fontAxes: ({ "slnt": 0, "wdth": 120, "wght": 500, "GRAD": 0, "ROND": 99 })

    function mix(a, b, f) {
        return Qt.rgba(a.r + (b.r - a.r) * f, a.g + (b.g - a.g) * f,
                       a.b + (b.b - a.b) * f, a.a + (b.a - a.a) * f)
    }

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
            overviewWin.palette = found
            overviewWin.paletteRevision += 1
        }
    }

    visible: keepAlive
    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    WlrLayershell.namespace: "qs-workspace-overview"
    mask: Region { item: overviewWin.open ? panelOuter : null }

    Shortcut {
        sequence: "Escape"
        enabled: overviewWin.open
        onActivated: overviewWin.requestClose()
    }

    MouseArea {
        anchors.fill: parent
        enabled: overviewWin.open
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: overviewWin.requestClose()
    }

    Item {
        id: revealClip
        readonly property real fullHeight: Math.min(parent.height - 134, 411)
        anchors.top: parent.top
        anchors.topMargin: 56
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width - 120, 1560)
        height: overviewWin.open ? fullHeight : 0
        clip: true

        Behavior on height {
            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
        }

        Rectangle {
            id: panelOuter
            readonly property real corner: 36
            width: revealClip.width
            height: revealClip.fullHeight
            y: overviewWin.open ? 0 : -24
            opacity: overviewWin.open ? 1.0 : 0.0
            radius: corner

            Behavior on y {
                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
            }
            Behavior on opacity {
                NumberAnimation { duration: 150; easing.type: Easing.OutQuad }
            }

            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.alpha(overviewWin.surfaceContainer, 0.65) }
                GradientStop { position: 1.0; color: Qt.alpha(overviewWin.surfaceTint, 0.70) }
            }

            Rectangle {
                id: panelInner
                anchors.fill: parent
                anchors.margins: 1
                radius: Math.max(0, panelOuter.corner - 1)
                gradient: Gradient {
                    GradientStop { position: 0.00; color: overviewWin.darkBase }
                    GradientStop { position: 0.38; color: overviewWin.surfaceLowest }
                    GradientStop { position: 0.76; color: overviewWin.mix(overviewWin.surfaceLowest, overviewWin.surfaceTint, 0.22) }
                    GradientStop { position: 1.00; color: overviewWin.mix(overviewWin.surfaceLowest, overviewWin.surfaceTint, 0.34) }
                }
                Canvas {
                    id: insetGlow
                    anchors.fill: parent
                    property color tint: overviewWin.surfaceTint
                    onTintChanged: requestPaint()
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d")
                        const w = Math.floor(width), h = Math.floor(height)
                        ctx.reset()
                        if (w <= 0 || h <= 0) return
                        const r = Math.min(panelInner.radius, h / 2)
                        const k = h / 40
                        function dist(x, y) {
                            const qx = Math.abs(x - w / 2) - (w / 2 - r)
                            const qy = Math.abs(y - h / 2) - (h / 2 - r)
                            const ox = Math.max(qx, 0), oy = Math.max(qy, 0)
                            return Math.sqrt(ox * ox + oy * oy) + Math.min(Math.max(qx, qy), 0) - r
                        }
                        function alphaAt(x, y, lower) {
                            const edge = Math.max(0, Math.min(1, 0.5 - dist(x + 0.5, y + 0.5)))
                            const t = dist(x + 0.5, y + 0.5 + 3 * k) / (4.5 * k)
                            return Math.round(255 * 0.48 / (1 + Math.exp(-1.7 * t)) * edge * lower)
                        }
                        const half = Math.ceil(w / 2)
                        for (let y = 0; y < h; y++) {
                            const lower = Math.max(0, Math.min(1, (y + 0.5 - 0.075 * h) / (0.425 * h)))
                            if (lower === 0) continue
                            let start = 0, prev = alphaAt(0, y, lower)
                            for (let x = 1; x <= half; x++) {
                                const a = x < half ? alphaAt(x, y, lower) : -1
                                if (a === prev) continue
                                if (prev > 0) {
                                    ctx.fillStyle = Qt.rgba(tint.r, tint.g, tint.b, prev / 255)
                                    ctx.fillRect(start, y, x - start, 1)
                                    const left = Math.max(w - x, half)
                                    if (w - start > left) ctx.fillRect(left, y, w - start - left, 1)
                                }
                                start = x
                                prev = a
                            }
                        }
                    }
                }
                GridLayout {
                    id: wsGrid
                    z: 2
                    anchors.fill: parent
                    anchors.margins: 14
                    columns: 4
                    rows: 2
                    columnSpacing: 8
                    rowSpacing: 8

                    Repeater {
                        model: 8
                        delegate: Rectangle {
                            id: cell
                            required property int index
                            readonly property int wsNum: index + 1
                            readonly property bool isActive: overviewWin.activeWorkspace === wsNum
                            readonly property var wsClients: overviewWin.occupiedMap[wsNum] || []
                            readonly property bool isOccupied: wsClients.length > 0
                            readonly property color blendedTile: overviewWin.mix(overviewWin.tileBase, overviewWin.surfaceTint, 0.14)

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 21
                            color: cellMouse.containsMouse
                                ? Qt.alpha(blendedTile, 0.40)
                                : (isActive ? Qt.alpha(blendedTile, 0.32) : Qt.alpha(blendedTile, 0.22))
                            border.width: isActive ? 1.5 : 1
                            border.color: isActive
                                ? Qt.alpha(overviewWin.surfaceTint, 0.80)
                                : Qt.alpha(overviewWin.onSurface, 0.14)

                            Behavior on color {
                                ColorAnimation { duration: 120 }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: String(cell.wsNum)
                                color: cell.isActive
                                    ? overviewWin.surfaceTint
                                    : Qt.alpha(overviewWin.onSurface, 0.40)
                                opacity: cell.isOccupied ? 0.22 : 0.85
                                font.family: "Google Sans Flex"
                                font.pixelSize: 96
                                font.weight: Font.Medium
                                font.variableAxes: overviewWin.fontAxes
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 6
                                spacing: 4
                                visible: cell.isOccupied

                                Repeater {
                                    model: cell.wsClients.slice(0, 3)
                                    delegate: Rectangle {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        radius: 4
                                        color: Qt.alpha(overviewWin.surfaceLowest, 0.85)
                                        border.width: 1
                                        border.color: Qt.alpha(overviewWin.onSurface, 0.16)

                                        Column {
                                            anchors.centerIn: parent
                                            spacing: 4

                                            Rectangle {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                width: 34
                                                height: 34
                                                radius: 10
                                                color: blendedTile

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: (modelData.class || "?").charAt(0).toUpperCase()
                                                    color: overviewWin.surfaceTint
                                                    font.family: "Google Sans Flex"
                                                    font.pixelSize: 16
                                                    font.weight: Font.Medium
                                                    font.variableAxes: overviewWin.fontAxes
                                                }
                                            }

                                            Text {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                text: modelData.class || "Window"
                                                color: overviewWin.onSurface
                                                font.family: "Google Sans Flex"
                                                font.pixelSize: 11
                                                font.weight: Font.Medium
                                                font.variableAxes: overviewWin.fontAxes
                                            }
                                        }
                                    }
                                }
                            }

                            MouseArea {
                                id: cellMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Quickshell.execDetached(["/usr/bin/hyprctl", "dispatch", "workspace", String(cell.wsNum)]);
                                    overviewWin.requestClose();
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
