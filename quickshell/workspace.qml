// Centered Hyprland workspace pill component
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Widgets

Item {
    id: wsPillRoot

    implicitWidth: pill.width
    implicitHeight: pill.height

    property int activeWs: 1
    property var firstWindow: ({})   // ws id -> { address, cls }
    property bool refreshPending: false

    readonly property color surfaceTint: Theme.surfaceTint.a > 0 ? Theme.surfaceTint : "#d4b5ea"
    readonly property color onSurface: Theme.onSurface.a > 0 ? Theme.onSurface : "#f3edf7"
    readonly property color onSecondary: Theme.onSecondary.a > 0 ? Theme.onSecondary : "#2e193b"
    readonly property color surfaceContainer: Theme.surfaceContainer.a > 0 ? Theme.surfaceContainer : "#221a24"
    readonly property color surfaceHighest: Theme.surfaceHighest.a > 0 ? Theme.surfaceHighest : "#2e2431"

    function refresh() {
        if (query.running) refreshPending = true
        else query.running = true
    }

    function apply(json) {
        try {
            const data = JSON.parse((json || "{}").trim())
            const occ = {}
            const clients = Array.isArray(data.clients) ? data.clients : []
            for (const c of clients) {
                const ws = c.workspace ? parseInt(c.workspace.id, 10) : -1
                if (isNaN(ws) || ws < 1 || ws > 8) continue
                if (!occ[ws]) occ[ws] = []
                occ[ws].push({ address: c.address, cls: (c["class"] || c.initialClass || "").toLowerCase() })
            }
            const next = {}
            for (const ws in occ) {
                const old = firstWindow[ws]
                next[ws] = old && occ[ws].some(w => w.address === old.address) ? old : occ[ws][0]
            }
            firstWindow = next
            if (data.active && data.active.id !== undefined) {
                const activeId = parseInt(data.active.id, 10)
                if (!isNaN(activeId) && activeId > 0) activeWs = activeId
            }
        } catch (e) {}
    }

    Process {
        id: query
        command: [
            "sh", "-c",
            "printf '{\"active\":'; hyprctl -j activeworkspace; " +
            "printf ',\"clients\":'; hyprctl -j clients; printf '}'"
        ]
        running: true
        stdout: StdioCollector { onStreamFinished: wsPillRoot.apply(text) }
        onRunningChanged: {
            if (!running && wsPillRoot.refreshPending) {
                wsPillRoot.refreshPending = false
                Qt.callLater(wsPillRoot.refresh)
            }
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (["workspace", "workspacev2", "focusedmon", "openwindow", "closewindow", "movewindow"].includes(event.name))
                wsPillRoot.refresh()
        }
    }

    function iconFor(cls) {
        DesktopEntries.applications.values
        const entry = DesktopEntries.heuristicLookup(cls)
        return Quickshell.iconPath(entry && entry.icon ? entry.icon : cls, "application-x-executable")
    }

    Rectangle {
        id: pill
        width: 8 * 30 + 16
        height: 42
        radius: height / 2
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(wsPillRoot.surfaceContainer, 0.70) }
            GradientStop { position: 1; color: Qt.alpha(wsPillRoot.surfaceTint, 0.70) }
        }

        Rectangle {
            id: pillInner
            anchors.fill: parent
            anchors.margins: 1
            radius: height / 2
            gradient: Gradient {
                GradientStop { position: 0.00; color: wsPillRoot.surfaceHighest }
                GradientStop { position: 0.52; color: wsPillRoot.surfaceHighest }
                GradientStop { position: 1.00; color: Theme.mix(wsPillRoot.surfaceHighest, wsPillRoot.surfaceTint, 0.32) }
            }

            Canvas {
                id: insetCanvas
                anchors.fill: parent
                property color tint: wsPillRoot.surfaceTint
                onTintChanged: requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                onPaint: {
                    const ctx = getContext("2d")
                    const w = width, h = height
                    ctx.clearRect(0, 0, w, h)
                    if (w <= 0 || h <= 0) return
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

        Row {
            anchors.centerIn: parent

            Repeater {
                model: 8

                Item {
                    id: cell
                    required property int index
                    readonly property int ws: index + 1
                    readonly property var win: wsPillRoot.firstWindow[ws]
                    readonly property bool active: ws === wsPillRoot.activeWs
                    readonly property bool occupied: win !== undefined
                    readonly property bool joinPrev: wsPillRoot.firstWindow[ws - 1] !== undefined && ws - 1 !== wsPillRoot.activeWs
                    readonly property bool joinNext: wsPillRoot.firstWindow[ws + 1] !== undefined && ws + 1 !== wsPillRoot.activeWs
                    width: 30
                    height: 26

                    Rectangle {
                        visible: !cell.active && !cell.occupied
                        anchors.centerIn: parent
                        width: 6; height: 6; radius: 3
                        color: Qt.alpha(wsPillRoot.onSurface, 0.35)
                    }

                    Rectangle {
                        readonly property bool left: !cell.active && cell.joinPrev
                        readonly property bool right: !cell.active && cell.joinNext
                        visible: cell.active || cell.occupied
                        x: left ? 0 : 2
                        width: 30 - (left ? 0 : 2) - (right ? 0 : 2)
                        height: 26
                        topLeftRadius: left ? 4 : 13
                        bottomLeftRadius: left ? 4 : 13
                        topRightRadius: right ? 4 : 13
                        bottomRightRadius: right ? 4 : 13
                        color: cell.active ? wsPillRoot.surfaceTint : Qt.alpha(wsPillRoot.surfaceContainer, 0.85)
                    }

                    IconImage {
                        visible: cell.occupied
                        anchors.centerIn: parent
                        implicitSize: 16
                        source: cell.occupied ? wsPillRoot.iconFor(cell.win.cls) : ""
                    }

                    Rectangle {
                        visible: cell.active && !cell.occupied
                        anchors.centerIn: parent
                        width: 6; height: 6; radius: 3
                        color: wsPillRoot.onSecondary
                    }

                    MouseArea {
                    id: cellMouse
                    anchors.fill: parent
                    z: 10
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (typeof wsPillRoot !== "undefined") wsPillRoot.activeWs = cell.ws
                        else if (typeof root !== "undefined") root.activeWs = cell.ws
                        if (typeof Hyprland !== "undefined" && typeof Hyprland.dispatch === "function") {
                            Hyprland.dispatch("workspace " + cell.ws)
                        }
                        Quickshell.execDetached(["hyprctl", "dispatch", "workspace", String(cell.ws)])
                    }
                }`])
                        }
                    }
                }
            }
        }
    }
}
