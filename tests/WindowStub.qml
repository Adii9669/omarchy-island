import QtQuick
Item {
    property var screen
    property var mask
    property int exclusionMode
    property color color
    property bool backingWindowVisible: visible
    width: implicitWidth
    height: implicitHeight
}
