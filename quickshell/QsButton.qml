pragma ComponentBehavior: Bound
import QtQuick
import Quickshell

// General Material 3 Expressive Quick Settings button
// - span: 1 = small icon-only tile (4/row), 2 = wide icon+label tile (2/row), up to 4
// - badge: true = dark pill with lit 40x40 icon square; false = full-fill toggle tile
Rectangle {
    id: btn

    // Layout & appearance
    property int span: 2
    property string icon: "star"
    property string iconOff: ""
    property bool iconFilled: true
    property real iconSize: 20
    property string label: ""
    property string sublabel: ""
    property bool active: false
    property bool badge: false
    property bool morph: true
    property bool closeOnTrigger: false

    // Actions
    property var cmd: []
    property var cmdOn: []
    property var cmdOff: []
    signal triggered()
    signal closeRequested()

    // Theme tokens (inherited automatically from parent TileGrid when inside one)
    property color cPrimary: (parent && parent.cPrimary !== undefined) ? parent.cPrimary : "#D0BCFE"
    property color cOnPrimary: (parent && parent.cOnPrimary !== undefined) ? parent.cOnPrimary : "#381E72"
    property color cOnSurface: (parent && parent.cOnSurface !== undefined) ? parent.cOnSurface : "#FFFFFF"
    property color cTrack: (parent && parent.cTrack !== undefined) ? parent.cTrack : Qt.alpha(cOnPrimary, 0.6)
    property real uiScale: (parent && parent.uiScale !== undefined) ? parent.uiScale : 1.25

    readonly property int clampedSpan: Math.max(1, Math.min(4, span))
    readonly property real colUnit: (parent && parent.unitWidth !== undefined) ? parent.unitWidth : 63.5
    readonly property real colGap: (parent && parent.gap !== undefined) ? parent.gap : 6
    readonly property bool isSmall: clampedSpan === 1 || label.length === 0
    readonly property bool filledTile: active && !badge
    readonly property real baseRadius: morph ? (active ? 16 : 26) : 26
    readonly property bool pressed: btnMouse.pressed

    function fontAxes(w) { return ({ "slnt": 0, "wdth": 105, "wght": w, "GRAD": 0, "ROND": 99 }) }

    component SymIcon: Item {
        id: ic
        property real size: 20
        property bool filled: true
        property alias text: glyph.text
        property alias color: glyph.color
        width: size
        height: size

        Text {
            id: glyph
            anchors.centerIn: parent
            scale: 1 / btn.uiScale
            renderType: Text.NativeRendering
            font.family: "Material Symbols Rounded"
            font.pixelSize: ic.size * btn.uiScale
            font.preferShaping: true
            font.hintingPreference: Font.PreferNoHinting
            font.variableAxes: ({ "FILL": ic.filled ? 1 : 0, "wght": 500, "GRAD": 0,
                                  "opsz": Math.max(20, Math.min(48, ic.size)) })
        }
    }

    component LabelTxt: Text {
        property int wght: 600
        property real size: 12
        font.family: "Google Sans Flex"
        font.pixelSize: size
        font.weight: wght >= 700 ? Font.Bold : (wght >= 600 ? Font.DemiBold : Font.Medium)
        font.variableAxes: btn.fontAxes(wght)
        color: btn.cOnSurface
    }

    width: colUnit * clampedSpan + colGap * (clampedSpan - 1) - 0.01
    height: (parent && parent.tileHeight !== undefined) ? parent.tileHeight : 52

    radius: pressed ? Math.round(baseRadius * 0.55) : baseRadius
    Behavior on radius {
        NumberAnimation { duration: 240; easing.type: Easing.OutBack; easing.overshoot: 1.8 }
    }

    color: filledTile ? btn.cPrimary : btn.cTrack
    Behavior on color { ColorAnimation { duration: 160 } }

    // State layer
    Rectangle {
        anchors.fill: parent
        radius: btn.radius
        color: btn.filledTile ? btn.cOnPrimary : btn.cPrimary
        opacity: btnMouse.pressed ? 0.12 : (btnMouse.containsMouse ? 0.08 : 0)
        Behavior on opacity { NumberAnimation { duration: 120 } }
    }

    // Small (span 1): centered icon
    SymIcon {
        visible: btn.isSmall
        anchors.centerIn: parent
        size: btn.iconSize
        filled: btn.iconFilled
        text: (!btn.active && btn.iconOff.length > 0) ? btn.iconOff : btn.icon
        color: btn.filledTile ? btn.cOnPrimary : btn.cPrimary
    }

    // Wide (span >= 2) with split icon badge (Wi-Fi / Bluetooth style)
    Rectangle {
        visible: !btn.isSmall && btn.badge
        x: 6
        anchors.verticalCenter: parent.verticalCenter
        width: 40; height: 40; radius: 12
        color: btn.active ? btn.cPrimary : "transparent"
        Behavior on color { ColorAnimation { duration: 160 } }

        SymIcon {
            anchors.centerIn: parent
            size: btn.iconSize
            filled: btn.iconFilled
            text: (!btn.active && btn.iconOff.length > 0) ? btn.iconOff : btn.icon
            color: btn.active ? btn.cOnPrimary : btn.cPrimary
        }
    }

    // Wide (span >= 2) full-pill icon
    SymIcon {
        visible: !btn.isSmall && !btn.badge
        x: 18
        anchors.verticalCenter: parent.verticalCenter
        size: btn.iconSize
        filled: btn.iconFilled
        text: (!btn.active && btn.iconOff.length > 0) ? btn.iconOff : btn.icon
        color: btn.filledTile ? btn.cOnPrimary : btn.cPrimary
    }

    // Wrapped title when no sublabel is set
    LabelTxt {
        visible: !btn.isSmall && btn.sublabel.length === 0
        x: btn.badge ? 52 : 49
        width: parent.width - x - 10
        anchors.verticalCenter: parent.verticalCenter
        text: btn.label
        wght: 600
        lineHeight: 1.05
        wrapMode: Text.WordWrap
        maximumLineCount: 2
        elide: Text.ElideRight
        color: btn.filledTile ? btn.cOnPrimary : btn.cPrimary
    }

    // Stacked title + subtitle when sublabel is present
    Column {
        visible: !btn.isSmall && btn.sublabel.length > 0
        x: btn.badge ? 52 : 47
        width: parent.width - x - 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        LabelTxt {
            width: parent.width
            text: btn.label
            wght: 600
            elide: Text.ElideRight
            color: btn.filledTile ? btn.cOnPrimary : btn.cPrimary
        }
        LabelTxt {
            width: parent.width
            text: btn.sublabel
            size: 10
            wght: 450
            elide: Text.ElideRight
            color: btn.filledTile ? btn.cOnPrimary : btn.cPrimary
        }
    }

    MouseArea {
        id: btnMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            const nextState = !btn.active
            if (nextState && btn.cmdOn.length > 0) Quickshell.execDetached(btn.cmdOn)
            else if (!nextState && btn.cmdOff.length > 0) Quickshell.execDetached(btn.cmdOff)
            else if (btn.cmd.length > 0) Quickshell.execDetached(btn.cmd)
            btn.triggered()
            if (btn.closeOnTrigger) {
                btn.closeRequested()
                if (btn.parent && typeof btn.parent.closeRequested === "function")
                    btn.parent.closeRequested()
            }
        }
    }
}
