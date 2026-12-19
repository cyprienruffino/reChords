// A button, or a chip when selectable: black on white, inverted while
// pressed or selected. No animation, for e-ink.
import QtQuick

Rectangle {
    id: button

    property string text
    property bool selected: false
    property real fontSize: 28
    signal clicked()

    readonly property bool dark: tap.pressed || selected

    implicitWidth: label.implicitWidth + fontSize * 1.6
    implicitHeight: fontSize * 2.2
    radius: fontSize / 3
    border.width: Math.max(2, fontSize / 12)
    border.color: "black"
    color: dark ? "black" : "white"

    Text {
        id: label
        anchors.centerIn: parent
        text: button.text
        font.pixelSize: button.fontSize
        color: button.dark ? "white" : "black"
    }

    TapHandler {
        id: tap
        onTapped: button.clicked()
    }
}
