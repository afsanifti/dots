// Workspace pill: Quickshell port of ws_overlay.py (Qt 6.7+)
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Widgets

Item {
    id: root

    implicitWidth: pill.width
    implicitHeight: pill.height

    readonly property string helperPath: Quickshell.env("HOME") + "/.config/quickshell/ws_ipc.py"

    // ---------- colors ----------
    // Taken from matugen colors.css with #4F378B / #D0BCFF fallbacks.
    property var palette: ({})
    function pick(name) { return palette[name] || "transparent" }

    readonly property color primaryContainer: palette["primary_container"] || "#4F378B"
    readonly property color surfaceTint: palette["surface_tint"] || "#D0BCFF"
    readonly property color onSurface: pick("on_surface")
    readonly property color onSecondary: pick("on_secondary")
    readonly property color surfaceContainerLow: palette["surface_container_low"]
        || (onSecondary.a > 0 ? Qt.darker(onSecondary, 1.75) : "#1f1a1f")
    readonly property color surfaceContainer: palette["surface_container"]
        || (onSecondary.a > 0 ? Qt.darker(onSecondary, 1.55) : "#19131b")
    readonly property color surfaceContainerLowest: palette["surface_container_lowest"]
        || (onSecondary.a > 0 ? Qt.darker(onSecondary, 2.1) : "#110d11")
    readonly property color darkBase: Qt.darker(surfaceContainerLowest, 1.15)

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
            root.palette = found
            for (const n of ["surface_tint", "on_surface", "on_secondary",
                              "surface_container_low", "surface_container", "surface_container_lowest"])
                if (!found[n]) console.warn("colors.css is missing", n)
        }
    }

    // ---------- Hyprland state ----------
    property int activeWs: 1
    property var firstWindow: ({})   // ws id -> { address, cls }

    Component.onCompleted: {
        DesktopEntries.applications.values
    }

    function applyLine(line) {
        const clean = (line || "").trim()
        if (!clean) return
        try {
            const data = JSON.parse(clean)
            if (data.activeWs !== undefined && data.activeWs !== null) {
                const n = parseInt(data.activeWs, 10)
                if (!isNaN(n) && n >= 1 && n <= 8) root.activeWs = n
            }
            const wsMap = data.workspaces || {}
            const next = {}
            for (let ws = 1; ws <= 8; ws++) {
                const win = wsMap[String(ws)]
                if (win && win.cls) {
                    next[ws] = { address: win.address || "", cls: String(win.cls).toLowerCase() }
                }
            }
            root.firstWindow = next
        } catch (e) {}
    }

    function switchToWorkspace(ws) {
        root.activeWs = ws
        Quickshell.execDetached(["python3", root.helperPath, "focus", String(ws)])
    }

    Process {
        id: watcher
        command: ["python3", root.helperPath, "watch"]
        running: true
        stdout: SplitParser {
            onRead: function(line) { root.applyLine(line) }
        }
    }

    function iconFor(cls) {
        DesktopEntries.applications.values   // re-evaluate once entries have loaded
        const entry = DesktopEntries.heuristicLookup(cls)
        return Quickshell.iconPath(entry && entry.icon ? entry.icon : cls, "application-x-executable")
    }

    // ---------- pill ----------
    Rectangle {
        id: pill
        width: 8 * 30 + 16
        height: 42
        radius: height / 2
        // Subtle rim: unlit dark top edge, soft tint along the bottom edge
        gradient: Gradient {
            GradientStop { position: 0.00; color: root.darkBase }
            GradientStop { position: 0.55; color: root.mix(root.darkBase, root.primaryContainer, 0.35) }
            GradientStop { position: 1.00; color: root.mix(root.primaryContainer, root.surfaceTint, 0.38) }
        }

        Rectangle {
            id: pillInner
            anchors.fill: parent
            anchors.margins: 1
            radius: height / 2
            color: root.darkBase

            Canvas {
                id: insetCanvas
                anchors.fill: parent
                property color primary: root.primaryContainer
                property color tint: root.surfaceTint
                onPrimaryChanged: requestPaint()
                onTintChanged: requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                onPaint: {
                    const ctx = getContext("2d")
                    const w = width, h = height, r = h / 2
                    ctx.reset()
                    if (w <= 0 || h <= 0) return

                    function dist(x, y) {
                        const dx = x - Math.max(r, Math.min(w - r, x))
                        return Math.sqrt(dx * dx + (y - r) * (y - r)) - r
                    }

                    for (let y = 0; y < h; y++) {
                        const vy = (y + 0.5) / h
                        const vMask1 = Math.pow(Math.max(0, Math.min(1, (vy - 0.12) / 0.88)), 1.45)
                        const vMask2 = Math.pow(Math.max(0, Math.min(1, (vy - 0.30) / 0.70)), 1.60)
                        if (vMask1 <= 0.001 && vMask2 <= 0.001) continue

                        for (let x = 0; x < w; x++) {
                            const sd = dist(x + 0.5, y + 0.5)
                            const edge = Math.max(0, Math.min(1, 0.5 - sd))
                            if (edge <= 0) continue

                            const d = Math.max(0, -sd)

                            // 1. Broad #4F378B (primaryContainer) inner diffusion
                            const inward1 = Math.exp(-(d * d) / (2 * 6.5 * 6.5))
                            const a1 = 0.76 * inward1 * vMask1 * edge
                            if (a1 > 0.004) {
                                ctx.fillStyle = Qt.rgba(primary.r, primary.g, primary.b, a1)
                                ctx.fillRect(x, y, 1, 1)
                            }

                            // 2. Tighter #D0BCFF (surfaceTint) bottom & lower-cap specular rim
                            const inward2 = Math.exp(-(d * d) / (2 * 3.0 * 3.0))
                            const capFactor = Math.max(0, (r - Math.min(x + 0.5, w - (x + 0.5))) / r)
                            const cornerBoost = 0.65 + 0.55 * capFactor
                            const a2 = Math.min(1, 0.36 * inward2 * vMask2 * cornerBoost) * edge
                            if (a2 > 0.004) {
                                ctx.fillStyle = Qt.rgba(tint.r, tint.g, tint.b, a2)
                                ctx.fillRect(x, y, 1, 1)
                            }
                        }
                    }
                }
            }
        }

        // ---------- workspaces ----------
        Row {
            anchors.centerIn: parent

            Repeater {
                model: 8

                Item {
                    id: cell
                    required property int index
                    readonly property int ws: index + 1
                    readonly property var win: root.firstWindow[ws]
                    readonly property bool active: ws === root.activeWs
                    readonly property bool occupied: win !== undefined
                    readonly property bool joinPrev: root.firstWindow[ws - 1] !== undefined && ws - 1 !== root.activeWs
                    readonly property bool joinNext: root.firstWindow[ws + 1] !== undefined && ws + 1 !== root.activeWs
                    width: 30
                    height: 26

                    // empty dot
                    Rectangle {
                        visible: !cell.active && !cell.occupied
                        anchors.centerIn: parent
                        width: 6; height: 6; radius: 3
                        color: Qt.alpha(root.onSurface, 0.35)
                    }

                    // active circle / occupied badge (neighbours join up)
                    Rectangle {
                        readonly property bool joinLeft: !cell.active && cell.joinPrev
                        readonly property bool joinRight: !cell.active && cell.joinNext
                        visible: cell.active || cell.occupied
                        x: joinLeft ? 0 : 2
                        width: 30 - (joinLeft ? 0 : 2) - (joinRight ? 0 : 2)
                        height: 26
                        topLeftRadius: joinLeft ? 4 : 13
                        bottomLeftRadius: joinLeft ? 4 : 13
                        topRightRadius: joinRight ? 4 : 13
                        bottomRightRadius: joinRight ? 4 : 13
                        color: cell.active ? root.surfaceTint : Qt.alpha(root.surfaceContainerLow, 0.85)
                    }

                    IconImage {
                        visible: cell.occupied
                        anchors.centerIn: parent
                        implicitSize: 16
                        source: cell.occupied ? root.iconFor(cell.win.cls) : ""
                    }

                    // core dot for an active, empty workspace
                    Rectangle {
                        visible: cell.active && !cell.occupied
                        anchors.centerIn: parent
                        width: 6; height: 6; radius: 3
                        color: root.onSecondary
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.switchToWorkspace(cell.ws)
                    }
                }
            }
        }
    }
}
