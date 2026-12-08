pragma ComponentBehavior: Bound
import QtQuick

// 4-column auto-wrapping container (max 4 small buttons, min 2 wide buttons per row)
Flow {
    id: tGrid

    property int columns: 4
    property real gap: 6
    property real tileHeight: 52
    readonly property real unitWidth: (width - (columns - 1) * gap) / columns

    // Theme tokens passed down to child QsButton items
    property color cPrimary: "#D0BCFE"
    property color cOnPrimary: "#381E72"
    property color cOnSurface: "#FFFFFF"
    property color cTrack: Qt.alpha(cOnPrimary, 0.6)
    property real uiScale: 1.25

    signal closeRequested()

    spacing: gap
}
