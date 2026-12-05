// Styled bar label with Google Sans Flex variable axes
import QtQuick

Text {
    color: "#f3edf7"
    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
    font.family: "Google Sans Flex"
    font.pixelSize: 14
    font.weight: Font.Medium
    font.letterSpacing: 0.5
    font.variableAxes: ({ "wdth": 110, "wght": 500, "ROND": 99 })
}
