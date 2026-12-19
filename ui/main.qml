// ChordSquares: learning jazz seventh chords. Pick a note and a chord
// quality, and write the notes of the four chords that hold that note: as
// their root, third, fifth or seventh.
import QtQuick
import net.asivery.AppLoad 1.0

Rectangle {
    id: root

    // Whether xochitl's native ink works here: it needs the SDK's rm-sdk
    // xovi extension. Without it NativeInk lets the pen draw as a mouse, and
    // the backend's strokes would be drawn a second time, so they're dropped.
    readonly property bool nativeInk: {
        try {
            Qt.createQmlObject("import RmSdk; import QtQml; QtObject {}", root).destroy()
            return true
        } catch (error) {
            return false
        }
    }
    anchors.fill: parent
    color: "white"

    // Must match backend/main.cpp
    readonly property int msgScreen: 1
    readonly property int msgSolve: 2
    readonly property int msgRead: 3
    readonly property int msgCheck: 4
    readonly property int msgReady: 100
    readonly property int msgStroke: 101
    readonly property int msgSolution: 102
    readonly property int msgNote: 103
    readonly property int msgMarks: 104
    readonly property int msgError: 105

    // Sizes are the Paper Pro Move's (954 x 1696), scaled to fit the screen
    readonly property real unit: Math.min(width / 954, height / 1696)
    readonly property real margin: 32 * unit

    property var notes: ["C"]
    property var qualities: []
    property bool advanced: false
    property string note: "C"
    property string quality: "maj7"
    property var solution: null
    property var written: emptySquares()
    property var marks: emptySquares()
    property bool revealed: false
    property string status: ""

    readonly property var shownQualities: qualities.filter(q => advanced || !q.advanced)
    readonly property var currentQuality: qualities.find(q => q.id === quality) || ({ symbol: "", name: "" })

    // Called by AppLoad when the app is closed; stops the backend
    function unloading() {
        backend.terminate()
    }

    function emptySquares() {
        return ["", "", "", "", "", "", "", "", "", "", "", "", "", "", "", ""]
    }

    function pretty(note) {
        return note ? note[0] + note.slice(1).replace(/b/g, "♭").replace(/#/g, "♯") : ""
    }

    // A new puzzle, for the note and quality picked
    function newPuzzle() {
        squares.clear()
        picker.visible = false
        solution = null
        written = emptySquares()
        marks = emptySquares()
        revealed = false
        status = ""
        backend.sendMessage(msgSolve, note + " " + quality)
    }

    function random() {
        const pool = shownQualities
        let n, q
        do {
            n = notes[Math.floor(Math.random() * notes.length)]
            q = pool[Math.floor(Math.random() * pool.length)].id
        } while (n === note && q === quality && notes.length * pool.length > 1)
        note = n
        quality = q
        newPuzzle()
    }

    function setWritten(square, value) {
        const w = written.slice()
        w[square] = value
        written = w
        const m = marks.slice()
        m[square] = ""
        marks = m
        revealed = false
        status = ""
    }

    function check() {
        squares.flush()
        const squaresText = written.map((w, i) => squares.given(i) ? note : (w || "-"))
        backend.sendMessage(msgCheck, note + " " + quality + "\n" + squaresText.join(" "))
    }

    function showSolution() {
        if (!solution) {
            return
        }
        squares.clear()
        const w = []
        for (let square = 0; square < 16; square++) {
            w.push(solution.columns[Math.floor(square / 4)][square % 4])
        }
        written = w
        marks = emptySquares()
        revealed = true
        status = ""
    }

    function clearSquares() {
        squares.clear()
        written = emptySquares()
        marks = emptySquares()
        revealed = false
        status = ""
    }

    function summary(marks) {
        let right = 0, enharmonic = 0, wrong = 0, empty = 0
        for (let square = 0; square < 16; square++) {
            if (squares.given(square)) {
                continue
            }
            if (!written[square]) {
                empty++
            } else if (marks[square] === "right") {
                right++
            } else if (marks[square] === "enharmonic") {
                enharmonic++
            } else {
                wrong++
            }
        }
        if (right === 12) {
            return "All right!"
        }
        const parts = [right + " right"]
        if (enharmonic) {
            parts.push(enharmonic + " the right sound, but spelled otherwise (≈)")
        }
        if (wrong) {
            parts.push(wrong + " wrong")
        }
        if (empty) {
            parts.push(empty + " empty")
        }
        return parts.join(", ")
    }

    AppLoad {
        id: backend
        applicationID: "chordsquares" // must match manifest.json
        onMessageReceived: (type, contents) => {
            switch (type) {
            case root.msgReady: {
                const ready = JSON.parse(contents)
                root.notes = ready.notes
                root.qualities = ready.qualities
                backend.sendMessage(root.msgScreen, Math.round(root.width) + " " + Math.round(root.height))
                root.newPuzzle()
                break
            }
            case root.msgStroke:
                if (root.nativeInk) {
                    squares.penStroke(JSON.parse(contents))
                }
                break
            case root.msgSolution: {
                const solution = JSON.parse(contents)
                if (solution.note === root.note && solution.quality === root.quality) {
                    root.solution = solution
                }
                break
            }
            case root.msgNote: {
                const read = JSON.parse(contents)
                if (!squares.noteRead(read.square)) {
                    break
                }
                if (read.note) {
                    root.setWritten(read.square, read.note)
                } else {
                    root.status = "Couldn't read that: write it again, or tap the square to pick the note."
                }
                break
            }
            case root.msgMarks: {
                const marks = JSON.parse(contents).marks
                for (let square = 0; square < 16; square++) {
                    if (squares.given(square)) {
                        marks[square] = ""
                    }
                }
                root.marks = marks
                root.status = root.summary(marks)
                break
            }
            case root.msgError:
                root.status = contents
                break
            }
        }
    }

    Column {
        id: page
        anchors { fill: parent; margins: root.margin }
        spacing: 20 * root.unit

        // The title, and a random puzzle
        Item {
            width: page.width
            height: 80 * root.unit
            Text {
                anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                text: "ChordSquares"
                font.pixelSize: 44 * root.unit
                font.bold: true
            }
            Button {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                fontSize: 28 * root.unit
                text: "Random"
                onClicked: root.random()
            }
        }

        // The note
        Row {
            spacing: 8 * root.unit
            Repeater {
                model: root.notes
                delegate: Button {
                    required property string modelData
                    width: (page.width - 11 * 8 * root.unit) / 12
                    fontSize: 26 * root.unit
                    text: root.pretty(modelData)
                    selected: root.note === modelData
                    onClicked: {
                        root.note = modelData
                        root.newPuzzle()
                    }
                }
            }
        }

        // The chord quality, and the advanced ones
        Row {
            spacing: 8 * root.unit
            Repeater {
                model: root.shownQualities
                delegate: Button {
                    required property var modelData
                    width: Math.max(implicitWidth, 96 * root.unit)
                    fontSize: 26 * root.unit
                    text: modelData.symbol
                    selected: root.quality === modelData.id
                    onClicked: {
                        root.quality = modelData.id
                        root.newPuzzle()
                    }
                }
            }
            Button {
                fontSize: 26 * root.unit
                text: root.advanced ? "Fewer" : "More…"
                onClicked: {
                    root.advanced = !root.advanced
                    if (!root.advanced && root.currentQuality.advanced) {
                        root.quality = "maj7"
                        root.newPuzzle()
                    }
                }
            }
        }

        Text {
            width: page.width
            height: 76 * root.unit
            wrapMode: Text.Wrap
            verticalAlignment: Text.AlignVCenter
            font.pixelSize: 28 * root.unit
            text: "<b>" + root.pretty(root.note) + "</b> in " + root.currentQuality.name + " chords (<b>"
                + root.currentQuality.symbol + "</b>): write each chord's notes. In each column, "
                + root.pretty(root.note) + " is the chord's 1, 3, 5 or 7."
        }

        // The squares, with their degrees: each chord's notes up the column
        // (1, 3, 5, 7), the note's place in the chord along the bottom
        Item {
            id: board
            readonly property real labelWidth: 56 * root.unit
            readonly property real size: Math.floor(Math.min((page.width - labelWidth) / 4,
                (root.height - 2 * root.margin - 720 * root.unit) / 4))
            width: labelWidth + 4 * size
            height: 4 * size + 100 * root.unit
            anchors.horizontalCenter: parent.horizontalCenter

            Repeater {
                model: ["7", "5", "3", "1"]
                delegate: Text {
                    required property string modelData
                    required property int index
                    x: 0
                    y: index * board.size
                    width: board.labelWidth
                    height: board.size
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: modelData
                    font.pixelSize: 34 * root.unit
                    font.bold: true
                    font.italic: true
                    color: "#555"
                }
            }

            Squares {
                id: squares
                x: board.labelWidth
                size: board.size
                note: root.note
                written: root.written
                marks: root.marks
                revealed: root.revealed
                inkVisible: !picker.visible
                onRead: (square, strokes) => {
                    backend.sendMessage(root.msgRead, square + "\n"
                        + strokes.map(s => {
                            const points = []
                            for (let i = 0; i + 1 < s.length; i += 2) {
                                points.push(s[i].toFixed(1) + "," + s[i + 1].toFixed(1))
                            }
                            return points.join(" ")
                        }).join("\n"))
                }
                onTapped: square => {
                    picker.square = square
                    picker.note = root.written[square] || ""
                    picker.title = ["Root", "3rd", "5th", "7th"][square % 4] + " of the chord with "
                        + root.pretty(root.note) + " as its " + ["root", "3rd", "5th", "7th"][Math.floor(square / 4)]
                    // Over the half of the grid away from the square
                    picker.atTop = square % 4 < 2
                    picker.visible = true
                }
                onErased: square => root.setWritten(square, "")
            }

            Repeater {
                model: 4
                delegate: Column {
                    required property int index
                    x: board.labelWidth + index * board.size
                    y: 4 * board.size + 6 * root.unit
                    width: board.size
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: ["1", "3", "5", "7"][parent.index]
                        font.pixelSize: 34 * root.unit
                        font.bold: true
                        font.italic: true
                        color: "#555"
                    }
                    // The chord, once the solution is shown
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        visible: root.revealed && root.solution !== null
                        text: root.solution ? root.pretty(root.solution.chords[parent.index].replace(/^([A-G][b#]*).*/, "$1"))
                            + root.solution.chords[parent.index].replace(/^[A-G][b#]*/, "") : ""
                        font.pixelSize: 30 * root.unit
                    }
                }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 24 * root.unit
            Button {
                width: 220 * root.unit
                fontSize: 30 * root.unit
                text: "Check"
                onClicked: root.check()
            }
            Button {
                width: 220 * root.unit
                fontSize: 30 * root.unit
                text: "Solution"
                onClicked: root.showSolution()
            }
            Button {
                width: 220 * root.unit
                fontSize: 30 * root.unit
                text: "Clear"
                onClicked: root.clearSquares()
            }
        }

        Text {
            width: page.width
            wrapMode: Text.Wrap
            horizontalAlignment: Text.AlignHCenter
            font.pixelSize: 28 * root.unit
            text: root.status || "Write in the squares with the pen; tap one to pick its note instead, or empty it with the eraser."
            color: root.status ? "black" : "#555"
        }
    }

    NotePicker {
        id: picker
        property bool atTop: false
        visible: false
        unit: root.unit
        anchors.horizontalCenter: parent.horizontalCenter
        y: {
            const grid = squares.mapToItem(root, 0, 0)
            return atTop ? Math.max(root.margin, grid.y + squares.size * 2 - height - 16 * root.unit)
                         : Math.min(root.height - height - root.margin, grid.y + squares.size * 2 + 16 * root.unit)
        }
        onChosen: (square, note) => root.setWritten(square, note)
    }
}
