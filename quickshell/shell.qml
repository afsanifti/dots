import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root

    property bool controlPanelOpen: false

    ControlPanel {
        id: controlPanel
        open: root.controlPanelOpen
        onRequestClose: root.controlPanelOpen = false
    }

    property bool overviewOpen: false

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Notifications {}

    Process {
        id: toggleWatch
        running: true
        command: ["sh", "-c", "rm -f /tmp/qs_overview_fifo && mkfifo /tmp/qs_overview_fifo && while true; do cat /tmp/qs_overview_fifo; done"]
        stdout: SplitParser {
            onRead: line => {
                const cmd = line.trim();
                if (cmd === "toggle") root.overviewOpen = !root.overviewOpen;
                else if (cmd === "open") root.overviewOpen = true;
                else if (cmd === "close") root.overviewOpen = false;
            }
        }
    }

    WorkspaceOverview {
        id: overviewOverlay
        open: root.overviewOpen
        onRequestClose: root.overviewOpen = false
    }

    PanelWindow {
        id: panel
        anchors { top: true; left: true; right: true }
        margins.top: 0
        implicitHeight: 48
        color: "transparent"
        exclusionMode: ExclusionMode.Auto
        WlrLayershell.layer: WlrLayer.Overlay
        mask: Region { item: barRow }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.00; color: Qt.rgba(0, 0, 0, 0.48) }
                GradientStop { position: 0.55; color: Qt.rgba(0, 0, 0, 0.16) }
                GradientStop { position: 1.00; color: Qt.rgba(0, 0, 0, 0.0) }
            }
        }

        Item {
            id: barRow
            anchors.fill: parent
            anchors.topMargin: 4
            anchors.leftMargin: 16
            anchors.rightMargin: 16

            ActiveWindow {
                id: leftWindow
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
            }

            BarText {
                id: dayLabel
                anchors.right: wsPill.left
                anchors.rightMargin: 24
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDateTime(clock.date, "dddd")
            }

            WorkspacePill {
                id: wsPill
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
            }

            BarText {
                id: clockLabel
                anchors.left: wsPill.right
                anchors.leftMargin: 24
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDateTime(clock.date, "h:mm AP").replace(/\s*[AP]M$/i, "")
                      + "  ●  " + Qt.formatDateTime(clock.date, "d MMM")
            }

            StatusIndicators {
                onBunClicked: root.controlPanelOpen = !root.controlPanelOpen
                id: rightStatus
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
}
