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

    signal requestClose()

    function reloadPalette() {
        paletteProc.running = false
        paletteProc.running = true
    }

    onOpenChanged: {
        if (open) reloadPalette()
    }

    Component.onCompleted: reloadPalette()

    function pick(name) { return palette[name] || "transparent" }

    readonly property color surfaceTint: pick("surface_tint").a > 0 ? pick("surface_tint") : "#ffb1c3"
    readonly property color onSurface: pick("on_surface").a > 0 ? pick("on_surface") : "#efdee1"
    readonly property color onSecondary: pick("on_secondary")
    readonly property color surfaceContainerLow: palette["surface_container_low"]
        || (onSecondary.a > 0 ? Qt.darker(onSecondary, 1.75) : "#22191b")
    readonly property color surfaceContainer: palette["surface_container"]
        || (onSecondary.a > 0 ? Qt.darker(onSecondary, 1.55) : "#261d1f")
    readonly property color surfaceLowest: palette["surface_container_lowest"]
        || (onSecondary.a > 0 ? Qt.darker(onSecondary, 2.1) : "#140c0e")
    readonly property color darkBase: Qt.darker(surfaceLowest, 1.15)
    readonly property color tileBase: palette["surface_container_highest"]
        || "#3c3234"

    readonly property var fontAxes: ({ "slnt": 0, "wdth": 120, "wght": 500, "GRAD": 0, "ROND": 99 })

    function mix(a, b, f) {
        return Qt.rgba(a.r + (b.r - a.r) * f, a.g + (b.g - a.g) * f,
                       a.b + (b.b - a.b) * f, a.a + (b.a - a.a) * f)
    }

    Process {
        id: paletteProc
        command: ["sh", "-c", "cat \"$HOME/.config/waybar/colors.css\" 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const re = /@define-color\s+(\w+)\s+(#[0-9a-fA-F]{6})\s*;/g
                const found = {}
                let m
                while ((m = re.exec(text)) !== null) found[m[1]] = m[2]
                overviewWin.palette = found
                insetGlowCanvas.requestPaint()
            }
        }
    }

    visible: open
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
    mask: Region { item: panelOuter }


    Shortcut {
        sequence: "Escape"
        enabled: overviewWin.open
        onActivated: overviewWin.requestClose()
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: overviewWin.requestClose()
    }

    Rectangle {
        id: panelOuter
        readonly property real corner: 36
        anchors.top: parent.top
        anchors.topMargin: 52
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width - 120, 1560)
        height: Math.min(parent.height - 130, 411)
        radius: corner
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.alpha(overviewWin.surfaceContainerLow, 0.75) }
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
            Rectangle {
                id: insetGlowOverlay
                anchors.fill: parent
                radius: panelInner.radius
                color: "transparent"
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "transparent" }
                    GradientStop { position: 0.65; color: Qt.alpha(overviewWin.surfaceTint, 0.04) }
                    GradientStop { position: 1.0; color: Qt.alpha(overviewWin.surfaceTint, 0.18) }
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
                        radius: 6
                        color: cellMouse.containsMouse
                            ? Qt.alpha(blendedTile, 0.56)
                            : (isActive ? Qt.alpha(blendedTile, 0.48) : Qt.alpha(blendedTile, 0.38))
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
