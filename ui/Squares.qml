// The puzzle's 16 squares, written in with the pen.
//
// Squares are numbered column by column: square = column * 4 + place. The
// column is the given note's place in that chord, the place the note's in
// its chord (0 root, 1 third, 2 fifth, 3 seventh); the seventh is on top.
// The squares where column and place are equal hold the given note.
//
// Notes are written with xochitl's native ink (NativeInk), whose strokes the
// backend records and the app passes on to penStroke(). A square is read
// once the pen has left it for a moment, or writes in another one; a tap
// with the pen opens it in the note picker, the eraser empties it.
import QtQuick

Item {
    id: squares

    property real size: 200       // a square's side
    property string note: ""      // the given note
    property var written: []      // the notes in the squares, "" if empty
    property var marks: []        // after a check: "right", "enharmonic", "wrong" or ""
    property bool revealed: false // the solution is shown
    property bool inkVisible: true

    // A square's strokes to read, in its own pixels: flat lists of x, y
    signal read(int square, var strokes)
    // Tapped: to pick its note by hand
    signal tapped(int square)
    // Emptied with the eraser
    signal erased(int square)

    width: size * 4
    height: size * 4

    function given(square) {
        return Math.floor(square / 4) === square % 4
    }

    function pretty(note) {
        return note ? note[0] + note.slice(1).replace(/b/g, "♭").replace(/#/g, "♯") : ""
    }

    // The square under a point, or -1
    function squareAt(x, y) {
        const column = Math.floor(x / size)
        const row = Math.floor(y / size)
        if (column < 0 || column > 3 || row < 0 || row > 3) {
            return -1
        }
        return column * 4 + (3 - row)
    }

    function origin(square) {
        return Qt.point(Math.floor(square / 4) * size, (3 - square % 4) * size)
    }

    function boundsOf(points) {
        let left = Infinity, top = Infinity, right = -Infinity, bottom = -Infinity
        for (let i = 0; i + 1 < points.length; i += 2) {
            left = Math.min(left, points[i]); right = Math.max(right, points[i])
            top = Math.min(top, points[i + 1]); bottom = Math.max(bottom, points[i + 1])
        }
        return { left: left, top: top, right: right, bottom: bottom }
    }

    function squareOfStroke(points) {
        const b = boundsOf(points)
        return squareAt((b.left + b.right) / 2, (b.top + b.bottom) / 2)
    }

    // The square being written in, and its strokes, in its own pixels; and
    // those being read, by square, until their note comes back
    property var pending: ({ square: -1, strokes: [] })
    property var reading: ({})

    // A stroke in this item's coordinates: whether it's kept as ink
    function stroke(points, eraser) {
        const b = boundsOf(points)
        if (eraser) {
            const emptied = {}
            for (let i = 0; i + 1 < points.length; i += 2) {
                const square = squareAt(points[i], points[i + 1])
                if (square >= 0 && !given(square)) {
                    emptied[square] = true
                }
            }
            for (const key of Object.keys(emptied)) {
                const square = Number(key)
                if (pending.square === square) {
                    pending = { square: -1, strokes: [] }
                    readTimer.stop()
                }
                removeInk(square)
                erased(square)
            }
            return false
        }
        const square = squareAt((b.left + b.right) / 2, (b.top + b.bottom) / 2)
        if (square < 0 || given(square)) {
            return false
        }
        if (b.right - b.left < 10 && b.bottom - b.top < 10) {
            flush()
            tapped(square)
            return false
        }
        if (pending.square >= 0 && pending.square !== square) {
            flush()
        }
        const o = origin(square)
        const local = []
        for (let i = 0; i + 1 < points.length; i += 2) {
            local.push(points[i] - o.x, points[i + 1] - o.y)
        }
        // Written again while being read: read it all again
        const before = pending.square === square ? pending.strokes : (reading[square] || [])
        pending = { square: square, strokes: before.concat([local]) }
        readTimer.restart()
        return true
    }

    // Sends the square written in to be read
    function flush() {
        readTimer.stop()
        if (pending.square < 0) {
            return
        }
        const r = Object.assign({}, reading)
        r[pending.square] = pending.strokes
        reading = r
        read(pending.square, pending.strokes)
        pending = { square: -1, strokes: [] }
    }

    // The note read in a square came back: whether to use it (not if the
    // square was written in again since)
    function noteRead(square) {
        if (pending.square === square) {
            return false
        }
        const r = Object.assign({}, reading)
        delete r[square]
        reading = r
        removeInk(square)
        return true
    }

    function removeInk(square) {
        ink.strokes = ink.strokes.filter(s => squareOfStroke(s) !== square)
    }

    // A new puzzle
    function clear() {
        readTimer.stop()
        pending = { square: -1, strokes: [] }
        reading = {}
        ink.strokes = []
    }

    // From the backend, in screen pixels
    function penStroke(message) {
        if (!ink.visible) {
            return
        }
        const points = []
        for (let i = 0; i + 1 < message.points.length; i += 2) {
            const point = ink.mapFromGlobal(message.points[i], message.points[i + 1])
            points.push(point.x, point.y)
        }
        if (stroke(points, message.eraser)) {
            ink.strokes = ink.strokes.concat([points])
        }
    }

    Timer {
        id: readTimer
        interval: 1000
        onTriggered: squares.flush()
    }

    Repeater {
        model: 16
        delegate: Rectangle {
            id: cell
            required property int index
            readonly property int square: index
            readonly property bool isGiven: squares.given(square)
            readonly property string mark: squares.marks[square] || ""
            readonly property string text: isGiven ? squares.note : (squares.written[square] || "")
            x: Math.floor(square / 4) * squares.size
            y: (3 - square % 4) * squares.size
            width: squares.size
            height: squares.size
            color: isGiven ? "#d8d8d8" : "white"
            border.width: 2
            border.color: "black"

            Text {
                anchors.centerIn: parent
                text: squares.pretty(cell.text)
                font.pixelSize: squares.size * 0.36
                font.bold: cell.isGiven
                // The solution, shown: grey, where nothing was written
                color: squares.revealed && !cell.isGiven ? "#606060" : "black"
                font.italic: squares.revealed && !cell.isGiven
            }

            // After a check: a mark in the corner, and a heavy frame if wrong
            Rectangle {
                anchors { fill: parent; margins: 6 }
                visible: cell.mark === "wrong"
                color: "transparent"
                border.width: 6
                border.color: "black"
            }
            Text {
                anchors { top: parent.top; right: parent.right; margins: squares.size * 0.06 }
                visible: cell.mark !== ""
                text: cell.mark === "right" ? "✓" : cell.mark === "enharmonic" ? "≈" : "✗"
                font.pixelSize: squares.size * 0.2
                font.bold: true
            }

            // A finger tap opens it in the note picker
            TapHandler {
                enabled: !cell.isGiven
                acceptedDevices: PointerDevice.TouchScreen
                onTapped: {
                    squares.flush()
                    squares.tapped(cell.square)
                }
            }
        }
    }

    // The pen writes here, with xochitl's ink; strokes come from the backend
    // (or, on a PC, from the mouse)
    NativeInk {
        id: ink
        anchors.fill: parent
        visible: squares.inkVisible
        lineWidth: 3
        nativeLineThickness: 2
        onStrokesEdited: {
            if (isNative || strokes.length === 0) {
                return
            }
            const last = strokes[strokes.length - 1]
            if (!squares.stroke(last, false)) {
                strokes = strokes.slice(0, -1)
            }
        }
    }
}
