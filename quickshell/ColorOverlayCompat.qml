// Pass-through overlay when pre-tinted SVG is used directly
import QtQuick

Item {
    id: tintHelper
    property var target: null
    property color color: "transparent"
}
