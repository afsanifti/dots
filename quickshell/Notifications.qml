pragma ComponentBehavior: Bound
// Compact top-right notification popup using WorkspacePill gradient configuration
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Notifications

Scope {
    id: root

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
        }
    }

    readonly property var fontAxes: ({ "slnt": 0, "wdth": 120, "wght": 500, "GRAD": 0, "ROND": 99 })

    NotificationServer {
        id: server
        bodySupported: true
        actionsSupported: true
        onNotification: n => n.tracked = true
    }

    readonly property var list: server.trackedNotifications.values
    readonly property var current: list.length > 0 ? list[list.length - 1] : null

    component Surface: Rectangle {
        id: surface
        property real corner: 20
        radius: corner
        gradient: Gradient {
            GradientStop { position: 0.00; color: root.darkBase }
            GradientStop { position: 0.55; color: root.mix(root.darkBase, root.primaryContainer, 0.35) }
            GradientStop { position: 1.00; color: root.mix(root.primaryContainer, root.surfaceTint, 0.38) }
        }

        Rectangle {
            id: surfaceInner
            anchors.fill: parent
            anchors.margins: 1
            radius: Math.max(0, surface.corner - 1)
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
                    const w = width, h = height
                    const r = Math.min(surfaceInner.radius, Math.min(w, h) / 2)
                    ctx.reset()
                    if (w <= 0 || h <= 0 || r <= 0) return

                    function dist(x, y) {
                        const qx = Math.abs(x - w / 2) - Math.max(0, w / 2 - r)
                        const qy = Math.abs(y - h / 2) - Math.max(0, h / 2 - r)
                        const ox = Math.max(qx, 0), oy = Math.max(qy, 0)
                        return Math.sqrt(ox * ox + oy * oy) + Math.min(Math.max(qx, qy), 0) - r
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

                            const inward1 = Math.exp(-(d * d) / (2 * 6.5 * 6.5))
                            const a1 = 0.76 * inward1 * vMask1 * edge
                            if (a1 > 0.004) {
                                ctx.fillStyle = Qt.rgba(primary.r, primary.g, primary.b, a1)
                                ctx.fillRect(x, y, 1, 1)
                            }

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
    }

    PanelWindow {
        visible: root.current !== null
        anchors { top: true; right: true }
        margins { top: 52; right: 16 }
        implicitWidth: 356
        implicitHeight: card.height + 16
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        mask: Region { item: card }

        Surface {
            visible: root.list.length > 1
            width: card.width - 28
            height: card.height
            anchors.horizontalCenter: card.horizontalCenter
            y: card.y + 5
        }

        Surface {
            id: card
            x: 6
            y: 6
            width: 340
            height: Math.max(54, content.implicitHeight + 24)

            MouseArea {
                id: hover
                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    const n = root.current
                    if (!n) return
                    const action = n.actions.find(a => a.identifier === "default")
                    if (action) action.invoke()
                    else n.dismiss()
                }
            }

            Column {
                id: content
                anchors.verticalCenter: parent.verticalCenter
                x: 20
                width: parent.width - 56
                spacing: 2

                Text {
                    width: parent.width
                    text: root.current ? root.current.summary : ""
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: root.onSurface
                    font.family: "Google Sans Flex"
                    font.pixelSize: 14
                    font.weight: Font.Medium
                    font.variableAxes: root.fontAxes
                }

                Text {
                    width: parent.width
                    visible: text !== ""
                    text: root.current ? root.current.body : ""
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    color: Qt.alpha(root.onSurface, 0.75)
                    font.family: "Google Sans Flex"
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    font.variableAxes: root.fontAxes
                }
            }

            Timer {
                id: expiry
                interval: 5000
                running: root.current !== null && !hover.containsMouse
                         && root.current.urgency !== NotificationUrgency.Critical
                onTriggered: if (root.current) root.current.expire()
            }
            Connections {
                target: root
                function onCurrentChanged() { if (expiry.running) expiry.restart() }
            }
        }

        Rectangle {
            x: card.x + card.width - width + 4
            y: 0
            width: 28; height: 28; radius: 8
            color: root.surfaceContainerLowest

            Text {
                anchors.centerIn: parent
                text: "✕"
                color: root.onSurface
                font.pixelSize: 13
                font.family: "Google Sans Flex"
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: if (root.current) root.current.dismiss()
            }
        }
    }
}
