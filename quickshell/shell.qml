// Top-level Hyprland status bar shell
import QtQuick
import Quickshell
import Quickshell.Wayland

ShellRoot {
    id: root

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Notifications {}

    PanelWindow {
        id: panel
        anchors { top: true; left: true; right: true }
        margins.top: 0
        implicitHeight: 48
        color: "transparent"
        exclusionMode: ExclusionMode.Auto
        WlrLayershell.layer: WlrLayer.Overlay
        mask: Region { item: barRow }

        // Top-to-bottom status bar gradient matching Waybar window#waybar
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
