// Picks a square's note by hand: when the handwriting was misread, or to
// write without the pen. Each tap applies at once.
import QtQuick

Rectangle {
    id: picker

    property real unit: 1
    property int square: -1
    property string note: ""     // the square's note, "" if empty
    property string title: ""
    signal chosen(int square, string note)

    width: column.width + 64 * unit
    height: column.height + 64 * unit
    color: "white"
    border.width: 4
    border.color: "black"
    radius: 16 * unit

    readonly property string letter: note ? note[0] : ""
    readonly property string accidental: note ? note.slice(1) : ""

    function choose(letter, accidental) {
        note = letter ? letter + accidental : ""
        chosen(square, note)
    }

    // Keeps taps from reaching what's behind
    MouseArea { anchors.fill: parent }

    Column {
        id: column
        anchors.centerIn: parent
        spacing: 24 * picker.unit

        Text {
            text: picker.title
            font.pixelSize: 30 * picker.unit
            font.bold: true
        }
        Row {
            spacing: 12 * picker.unit
            Repeater {
                model: ["C", "D", "E", "F", "G", "A", "B"]
                delegate: Button {
                    required property string modelData
                    width: 84 * picker.unit
                    fontSize: 34 * picker.unit
                    text: modelData
                    selected: picker.letter === modelData
                    onClicked: picker.choose(modelData, picker.accidental)
                }
            }
        }
        Row {
            spacing: 12 * picker.unit
            Repeater {
                model: [["bb", "♭♭"], ["b", "♭"], ["", "♮"], ["#", "♯"], ["##", "♯♯"]]
                delegate: Button {
                    required property var modelData
                    width: 120 * picker.unit
                    fontSize: 34 * picker.unit
                    text: modelData[1]
                    selected: picker.letter !== "" && picker.accidental === modelData[0]
                    onClicked: picker.choose(picker.letter || "C", modelData[0])
                }
            }
        }
        Row {
            spacing: 12 * picker.unit
            Button {
                fontSize: 30 * picker.unit
                text: "Empty"
                onClicked: picker.choose("", "")
            }
            Button {
                fontSize: 30 * picker.unit
                text: "Done"
                onClicked: picker.visible = false
            }
        }
    }
}
