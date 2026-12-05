// Hyprland workspace state and desktop icon resolution
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

QtObject {
    id: state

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
        const next = {}
        for (const ws in occ) {
            const old = firstWindow[ws]
            next[ws] = old && occ[ws].some(w => w.address === old.address) ? old : occ[ws][0]
        }
        firstWindow = next
        activeWs = data.active.id
    }

    function iconFor(cls) {
        DesktopEntries.applications.values
        const entry = DesktopEntries.heuristicLookup(cls)
        return Quickshell.iconPath(entry && entry.icon ? entry.icon : cls, "application-x-executable")
    }

    property var _query: Process {
        id: query
        command: [
            "sh", "-c",
            "printf '{\"active\":'; hyprctl -j activeworkspace; printf ',\"clients\":'; hyprctl -j clients; printf '}'"
        ]
        running: true
        stdout: StdioCollector { onStreamFinished: state.apply(text) }
        onRunningChanged: {
            if (!running && state.refreshPending) {
                state.refreshPending = false
                Qt.callLater(state.refresh)
            }
        }
    }

    property var _ipc: Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (["workspace", "focusedmon", "openwindow", "closewindow", "movewindow"].includes(event.name))
                state.refresh()
        }
    }
}
