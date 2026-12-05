// Top-level Hyprland status bar shell
import QtQuick
import Quickshell
import Quickshell.Wayland

ShellRoot {
    id: root

    SystemClock { id: clock; precision: SystemClock.Minutes }

    PanelWindow {
        id: panel
        anchors { top: true; left: true; right: true }
        margins.top: 4
        implicitHeight: 44
        color: "transparent"
        exclusionMode: ExclusionMode.Auto
        WlrLayershell.layer: WlrLayer.Overlay
        mask: Region { item: barRow }

        Item {
            id: barRow
            anchors.fill: parent
            anchors.leftMargin: 16
            anchors.rightMargin: 16

            // Left: active window or desktop indicator
            ActiveWindow {
                id: leftWindow
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
            }

            // Center: day, workspace pill, and clock/date
            Row {
                id: centerCluster
                anchors.centerIn: parent
                spacing: 24

                BarText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Qt.formatDateTime(clock.date, "dddd")
                }

                WorkspacePill {
                    id: wsPill
                    anchors.verticalCenter: parent.verticalCenter
                }

                BarText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Qt.formatDateTime(clock.date, "h:mm AP").replace(/\s*[AP]M$/i, "")
                          + "  ●  " + Qt.formatDateTime(clock.date, "d MMM")
                }
            }

            // Right: Wi-Fi, battery pill, and tertiary bun.svg
            StatusIndicators {
                id: rightStatus
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
}
