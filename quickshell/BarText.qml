// Styled bar label with Google Sans Flex variable axes
import QtQuick

Text {
    color: "#f3edf7"
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    font.family: "Google Sans Flex"
    font.pixelSize: 14
    font.weight: Font.Medium
    font.letterSpacing: 0.5
    font.variableAxes: ({ "wdth": 120, "wght": 550, "ROND": 99 })
}
