// Material You theme loader for ~/.config/waybar/colors.css with surface fallbacks
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: theme

    property var palette: ({})
    function pick(name) { return palette[name] || "transparent" }

    readonly property color surfaceTint: pick("surface_tint")
    readonly property color tertiary: palette["tertiary"] || "#eab8c8"
    readonly property color onSurface: pick("on_surface")
    readonly property color onSecondary: pick("on_secondary")
    readonly property color onPrimary: pick("on_primary")
    readonly property color surfaceContainer: palette["surface_container_lowest"]
        || (onSecondary.a > 0 ? Qt.darker(onSecondary, 1.55) : "#221a24")
    readonly property color surfaceHighest: palette["surface_container_highest"]
        || (onSecondary.a > 0 ? Qt.darker(onSecondary, 1.15) : "#2e2431")

    function mix(a, b, f) {
        return Qt.rgba(a.r + (b.r - a.r) * f, a.g + (b.g - a.g) * f,
                       a.b + (b.b - a.b) * f, a.a + (b.a - a.a) * f)
    }


    property var _pollTimer: Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: colorsFile.reload()
    }

    property var _colorsFile: FileView {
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
            theme.palette = found
            for (const n of ["surface_tint", "tertiary", "on_surface", "on_secondary", "on_primary"])
                if (!found[n]) console.warn("colors.css is missing", n)
        }
    }
}
