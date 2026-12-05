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

    // ---------- colors ----------
    // All taken from matugen's output (colors.css), with darker fallbacks when missing.
    property var palette: ({})
    function pick(name) { return palette[name] || "transparent" }

    readonly property color surfaceTint: pick("surface_tint")
    readonly property color onSurface: pick("on_surface")
    readonly property color onSecondary: pick("on_secondary")
    readonly property color surfaceContainer: palette["surface_container"]
        || (onSecondary.a > 0 ? Qt.darker(onSecondary, 1.55) : "#221a24")
    readonly property color surfaceHighest: palette["surface_container_highest"]
        || (onSecondary.a > 0 ? Qt.darker(onSecondary, 1.15) : "#2e2431")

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
                              "surface_container", "surface_container_highest"])
                if (!found[n]) console.warn("colors.css is missing", n)
        }
    }

    // ---------- Hyprland state ----------
    property int activeWs: 1
    property var firstWindow: ({})   // ws id -> { address, cls }
    property bool refreshPending: false

    function refresh() {
        if (query.running) refreshPending = true
        else query.running = true
    }

    function apply(json) {
        const data = JSON.parse(json)
        const occ = {}
        for (const c of data.clients) {
            const ws = c.workspace ? c.workspace.id : -1
            if (ws < 1 || ws > 8) continue
            if (!occ[ws]) occ[ws] = []
            occ[ws].push({ address: c.address, cls: (c["class"] || "").toLowerCase() })
        }
        // keep showing the first window's icon while that window is still there
        const next = {}
        for (const ws in occ) {
            const old = firstWindow[ws]
            next[ws] = old && occ[ws].some(w => w.address === old.address) ? old : occ[ws][0]
        }
        firstWindow = next
        activeWs = data.active.id
    }

    Process {
        id: query
        command: ["sh", "-c",
            "printf '{\"active\":'; hyprctl -j activeworkspace; " +
            "printf ',\"clients\":'; hyprctl -j clients; printf '}'"]
        running: true
        stdout: StdioCollector { onStreamFinished: root.apply(text) }
        onRunningChanged: {
            if (!running && root.refreshPending) {
                root.refreshPending = false
                Qt.callLater(root.refresh)
            }
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (["workspace", "focusedmon", "openwindow", "closewindow", "movewindow"].includes(event.name))
                root.refresh()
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
        // 1px gradient border
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(root.surfaceContainer, 0.70) }
            GradientStop { position: 1; color: Qt.alpha(root.surfaceTint, 0.70) }
        }

        Rectangle {
            id: pillInner
            anchors.fill: parent
            anchors.margins: 1
            radius: height / 2
            gradient: Gradient {
                GradientStop { position: 0.00; color: root.surfaceHighest }
                GradientStop { position: 0.52; color: root.surfaceHighest }
                GradientStop { position: 1.00; color: root.mix(root.surfaceHighest, root.surfaceTint, 0.32) }
            }

            // CSS: inset 0 -6px 9px -3px alpha(surface_tint, 0.56)
            Canvas {
                id: insetCanvas
                anchors.fill: parent
                property color tint: root.surfaceTint
                onTintChanged: requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                onPaint: {
                    const ctx = getContext("2d")
                    const w = width, h = height
                    ctx.clearRect(0, 0, w, h)
                    if (w <= 0 || h <= 0) return
                    // blur approximated with stacked, offset layers
                    const z = [-1.86, -1.28, -0.92, -0.62, -0.36, -0.12,
                                0.12, 0.36, 0.62, 0.92, 1.28, 1.86]
                    const a = 1 - Math.pow(1 - 0.56, 1 / z.length)
                    ctx.save()
                    ctx.beginPath()
                    ctx.roundedRect(0, 0, w, h, h / 2, h / 2)
                    ctx.clip()
                    ctx.fillRule = Qt.OddEvenFill
                    ctx.fillStyle = Qt.rgba(tint.r, tint.g, tint.b, a)
                    for (const q of z) {
                        const e = 3 + q * 4.5
                        const hh = h + 2 * e
                        ctx.beginPath()
                        ctx.rect(-40, -40, w + 80, h + 80)
                        ctx.roundedRect(-e, -e - 6, w + 2 * e, hh, hh / 2, hh / 2)
                        ctx.fill()
                    }
                    ctx.restore()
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
                        color: cell.active ? root.surfaceTint : Qt.alpha(root.surfaceContainer, 0.85)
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
                        onClicked: Quickshell.execDetached(
                            ["hyprctl", "dispatch", "workspace", `${cell.ws}`])
                    }
                }
            }
        }
    }
}