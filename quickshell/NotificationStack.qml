import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property var stacks: []
    property bool expanded: false
    property int pillHeight: 46
    property int pillWidth: 340
    property int timeoutMs: 4000
    property int maxVisibleDepth: 3

    implicitWidth: pillWidth + 16
    implicitHeight: stackColumn.implicitHeight + 12

    property var palette: ({})
    function pick(name) { return palette[name] || "transparent" }

    readonly property color surfaceTint: pick("surface_tint").a > 0 ? pick("surface_tint") : "#b89fd4"
    readonly property color onSurface: pick("on_surface").a > 0 ? pick("on_surface") : "#f3edf7"
    readonly property color surfaceContainer: palette["surface_container"].a > 0 ? pick("surface_container") : "#1b1820"
    readonly property color surfaceHighest: palette["surface_container_highest"].a > 0 ? pick("surface_container_highest") : "#231e2b"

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

    function push(message, groupKey) {
        const key = groupKey || message
        const entry = {
            id: Date.now() + "_" + Math.random().toString(36).slice(2, 7),
            message: message,
            key: key
        }
        let next = root.stacks.slice()
        const idx = next.findIndex(g => g.key === key)
        if (idx >= 0) {
            const updated = Object.assign({}, next[idx])
            updated.items = [entry].concat(updated.items)
            next.splice(idx, 1)
            next.unshift(updated)
        } else {
            next.unshift({ key: key, items: [entry] })
        }
        root.stacks = next
    }

    function dismissItem(groupKey, itemId) {
        let next = []
        for (const g of root.stacks) {
            if (g.key !== groupKey) {
                next.push(g)
                continue
            }
            const remaining = g.items.filter(it => it.id !== itemId)
            if (remaining.length > 0) {
                next.push(Object.assign({}, g, { items: remaining }))
            }
        }
        root.stacks = next
        if (next.length === 0) root.expanded = false
    }

    Column {
        id: stackColumn
        x: 6
        y: 6
        width: root.pillWidth
        spacing: 10

        Repeater {
            model: root.stacks

            delegate: Item {
                id: groupDelegate
                required property var modelData
                readonly property var items: modelData.items
                readonly property int count: items.length
                readonly property int visibleCount: Math.min(count, root.maxVisibleDepth)

                width: root.pillWidth
                height: root.expanded
                    ? (visibleCount * (root.pillHeight + 10) - 10)
                    : (root.pillHeight + Math.max(0, visibleCount - 1) * 5)

                Behavior on height {
                    NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                }

                Repeater {
                    model: groupDelegate.visibleCount

                    delegate: Item {
                        id: cardItem
                        required property int index
                        readonly property var notifData: groupDelegate.items[index]
                        readonly property bool isFront: index === 0

                        z: groupDelegate.visibleCount - index
                        width: root.pillWidth
                        height: root.pillHeight
                        scale: root.expanded ? 1.0 : (1.0 - index * 0.03)
                        y: root.expanded
                            ? index * (root.pillHeight + 10)
                            : index * 5
                        opacity: isFront ? 1.0 : Math.max(0.55, 0.88 - index * 0.16)

                        Behavior on y {
                            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                        }
                        Behavior on scale {
                            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                        }
                        Behavior on opacity {
                            NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                        }

                        Timer {
                            interval: root.timeoutMs
                            running: cardItem.isFront
                            repeat: false
                            onTriggered: root.dismissItem(groupDelegate.modelData.key, cardItem.notifData.id)
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: height / 2
                            color: root.surfaceContainer
                            border.width: 1
                            border.color: Qt.alpha(root.surfaceTint, 0.35)

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 1
                                radius: height / 2
                                clip: true
                                color: root.surfaceHighest

                                Canvas {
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

                                        const leftGlow = ctx.createRadialGradient(18, h * 0.55, 2, 24, h * 0.55, h * 1.15)
                                        leftGlow.addColorStop(0.0, Qt.rgba(tint.r, tint.g, tint.b, 0.42))
                                        leftGlow.addColorStop(0.65, Qt.rgba(tint.r, tint.g, tint.b, 0.14))
                                        leftGlow.addColorStop(1.0, Qt.rgba(tint.r, tint.g, tint.b, 0.0))
                                        ctx.fillStyle = leftGlow
                                        ctx.fillRect(0, 0, w, h)

                                        const bottomGlow = ctx.createRadialGradient(w * 0.72, h + 4, 4, w * 0.72, h * 0.8, w * 0.45)
                                        bottomGlow.addColorStop(0.0, Qt.rgba(tint.r, tint.g, tint.b, 0.32))
                                        bottomGlow.addColorStop(0.7, Qt.rgba(tint.r, tint.g, tint.b, 0.08))
                                        bottomGlow.addColorStop(1.0, Qt.rgba(tint.r, tint.g, tint.b, 0.0))
                                        ctx.fillStyle = bottomGlow
                                        ctx.fillRect(0, 0, w, h)
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                enabled: cardItem.isFront && groupDelegate.count > 1
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.expanded = !root.expanded
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.leftMargin: 22
                                anchors.right: countBadge.visible ? countBadge.left : closeBtn.left
                                anchors.rightMargin: 12
                                text: cardItem.notifData.message
                                color: Qt.alpha(root.onSurface, 0.95)
                                font.pixelSize: 16
                                font.family: "Google Sans Flex"
                                elide: Text.ElideRight
                            }

                            Rectangle {
                                id: countBadge
                                visible: cardItem.isFront && groupDelegate.count > 1
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.right: closeBtn.left
                                anchors.rightMargin: 8
                                width: 22
                                height: 22
                                radius: 11
                                color: Qt.alpha(root.onSurface, 0.14)

                                Text {
                                    anchors.centerIn: parent
                                    text: groupDelegate.count
                                    color: Qt.alpha(root.onSurface, 0.88)
                                    font.pixelSize: 12
                                    font.family: "Google Sans Flex"
                                }
                            }

                            Rectangle {
                                id: closeBtn
                                z: 5
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.topMargin: -4
                                anchors.rightMargin: -4
                                width: 34
                                height: 34
                                radius: 10
                                color: closeMouse.containsMouse
                                    ? Qt.darker(root.surfaceContainer, 1.1)
                                    : Qt.alpha("#18161c", 0.92)

                                Text {
                                    anchors.centerIn: parent
                                    text: "×"
                                    color: Qt.alpha(root.onSurface, 0.85)
                                    font.pixelSize: 16
                                    font.family: "Google Sans Flex"
                                }

                                MouseArea {
                                    id: closeMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.dismissItem(
                                        groupDelegate.modelData.key,
                                        cardItem.notifData.id
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
