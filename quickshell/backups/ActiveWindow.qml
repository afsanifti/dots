// Active Hyprland window indicator with desktop fallback (arrow.svg + Destop / ~)
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Widgets

Item {
    id: activeWin

    property string winClass: ""
    property string winTitle: ""
    readonly property bool isDesktop: winClass.length === 0 && winTitle.length === 0

    readonly property var appEntry: winClass.length > 0
        ? DesktopEntries.heuristicLookup(winClass.toLowerCase())
        : null

    readonly property string appName: {
        if (isDesktop) return "Destop"
        if (appEntry && appEntry.name) return appEntry.name
        return winClass.charAt(0).toUpperCase() + winClass.slice(1)
    }

    readonly property string subtitle: {
        if (isDesktop) return "~"
        if (!winTitle) return ""
        const clean = winTitle.replace(/\s+[-—|]\s*(Helium|Google Chrome|Chromium|Brave|Firefox).*$/i, "").trim()
        const domainMatch = clean.match(/\b([a-z0-9-]+(?:\.[a-z0-9-]+)+)\b/i)
        if (domainMatch) return domainMatch[1].toLowerCase()
        return clean
    }

    readonly property color iconTint: Theme.tertiary.a > 0 ? Theme.tertiary : "#eab8c8"
    property int arrowRevision: 0
    onIconTintChanged: arrowRevision += 1

    implicitWidth: row.implicitWidth
    implicitHeight: 34
    visible: true

    function refresh() {
        if (winQuery.running) return
        winQuery.running = true
    }

    function applyWindow(raw) {
        const trimmed = (raw || "").trim()
        if (!trimmed || trimmed === "null" || trimmed === "{}") {
            activeWin.winClass = ""
            activeWin.winTitle = ""
            return
        }
        try {
            const obj = JSON.parse(trimmed)
            activeWin.winClass = obj["class"] || obj.initialClass || ""
            activeWin.winTitle = obj.title || obj.initialTitle || ""
        } catch (e) {
            activeWin.winClass = ""
            activeWin.winTitle = ""
        }
    }

    Process {
        id: winQuery
        command: ["hyprctl", "-j", "activewindow"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: activeWin.applyWindow(text)
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (["activewindow", "activewindowv2", "workspace", "focusedmon", "closewindow", "openwindow"].includes(event.name)) {
                activeWin.refresh()
            }
        }
    }

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        Item {
            width: 24
            height: 24
            anchors.verticalCenter: parent.verticalCenter

            Image {
                id: arrowImg
                anchors.fill: parent
                visible: activeWin.isDesktop && status === Image.Ready
                cache: false
                source: "file://" + Quickshell.env("HOME") + "/.config/quickshell/assets/arrow-tertiary.svg?v=" + activeWin.arrowRevision
                sourceSize: Qt.size(48, 48)
                fillMode: Image.PreserveAspectFit
                smooth: true
            }

            Canvas {
                anchors.fill: parent
                visible: activeWin.isDesktop && arrowImg.status !== Image.Ready
                onPaint: {
                    const ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    ctx.fillStyle = activeWin.iconTint
                    ctx.beginPath()
                    ctx.moveTo(width * 0.5, height * 0.14)
                    ctx.quadraticCurveTo(width * 0.56, height * 0.14, width * 0.62, height * 0.24)
                    ctx.lineTo(width * 0.88, height * 0.74)
                    ctx.quadraticCurveTo(width * 0.92, height * 0.82, width * 0.82, height * 0.85)
                    ctx.quadraticCurveTo(width * 0.5, height * 0.74, width * 0.18, height * 0.85)
                    ctx.quadraticCurveTo(width * 0.08, height * 0.82, width * 0.12, height * 0.74)
                    ctx.lineTo(width * 0.38, height * 0.24)
                    ctx.quadraticCurveTo(width * 0.44, height * 0.14, width * 0.5, height * 0.14)
                    ctx.closePath()
                    ctx.fill()
                }
            }

            IconImage {
                id: appIcon
                anchors.fill: parent
                implicitSize: 24
                visible: !activeWin.isDesktop && activeWin.winClass.length > 0
                source: (!activeWin.isDesktop && activeWin.winClass.length > 0)
                    ? Quickshell.iconPath(
                        (activeWin.appEntry && activeWin.appEntry.icon) ? activeWin.appEntry.icon : activeWin.winClass.toLowerCase(),
                        "application-x-executable"
                    )
                    : ""
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0

            Text {
                text: activeWin.appName
                color: "#ffffff"
                font.family: "Roboto Serif"
                font.italic: false
                font.pixelSize: 16
                font.weight: Font.Normal
                font.variableAxes: ({ "wdth": 125, "wght": 400, "GRAD": -35, "opsz": 16 })
                elide: Text.ElideRight
            }

            Text {
                visible: activeWin.subtitle.length > 0
                text: activeWin.subtitle
                color: Qt.alpha("#ffffff", 0.9)
                font.family: "Google Sans Flex"
                font.pixelSize: 12
                font.weight: Font.Medium
                font.variableAxes: ({ "wdth": 110, "wght": 500, "ROND": 99 })
                elide: Text.ElideRight
            }
        }
    }
}
