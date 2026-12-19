// ChordSquares' backend. AppLoad starts it with its socket path as the first
// argument, and its working directory set to the application directory.
//
// It records the pen's strokes (xochitl's native ink draws them but doesn't
// give them to the app), reads the notes written in the squares, and knows
// the chords. It keeps no state: the frontend has the game.

#include "appload.h"
#include "handwriting/chordreader.h"
#include "handwriting/glyphnet.h"
#include "pen_strokes.h"
#include "theory.h"

#include <cerrno>
#include <cstdio>
#include <iostream>
#include <sstream>
#include <string>
#include <vector>

#include <poll.h>

// Must match ui/main.qml
constexpr int MSG_SCREEN = 1; // frontend -> backend: "width height", the screen's size in pixels
constexpr int MSG_SOLVE = 2;  // frontend -> backend: "note quality", e.g. "D m7b5"
constexpr int MSG_READ = 3;   // frontend -> backend: "square\nx,y x,y …\n…", a stroke a line, in the square's pixels
constexpr int MSG_CHECK = 4;  // frontend -> backend: "note quality\nwritten …", the 16 squares, "-" if empty

constexpr int MSG_READY = 100;    // backend -> frontend: {"notes", "qualities": [{"id", "symbol", "name", "advanced"}]}
constexpr int MSG_STROKE = 101;   // backend -> frontend: a pen stroke, {"eraser", "points": [x, y, ...]} in screen pixels
constexpr int MSG_SOLUTION = 102; // backend -> frontend: {"note", "quality", "columns": [[root, third, fifth, seventh] x4], "chords"}
constexpr int MSG_NOTE = 103;     // backend -> frontend: {"square", "note"}, "" if it couldn't be read
constexpr int MSG_MARKS = 104;    // backend -> frontend: {"marks": ["right" | "enharmonic" | "wrong" | "" x16]}
constexpr int MSG_ERROR = 105;    // backend -> frontend: a message for the user

namespace {

// Squares are numbered column by column: square = column * 4 + place, the
// column being the note's place in that chord
constexpr int SQUARES = 16;

std::string quoted(const std::string &text)
{
    std::string out = "\"";
    for (char c : text) {
        if (c == '"' || c == '\\') {
            out += '\\';
        }
        out += c;
    }
    return out + "\"";
}

std::string strokeJson(const rmpen::Stroke &stroke)
{
    std::ostringstream json;
    json.setf(std::ios::fixed);
    json.precision(1);
    json << "{\"eraser\":" << (stroke.eraser ? "true" : "false") << ",\"points\":[";
    for (size_t i = 0; i < stroke.points.size(); i++) {
        json << (i ? "," : "") << stroke.points[i].x << ',' << stroke.points[i].y;
    }
    json << "]}";
    return json.str();
}

std::string readyJson()
{
    std::string json = "{\"notes\":[";
    for (size_t i = 0; i < theory::puzzleNotes().size(); i++) {
        json += (i ? "," : "") + quoted(theory::puzzleNotes()[i]);
    }
    json += "],\"qualities\":[";
    for (size_t i = 0; i < theory::qualities().size(); i++) {
        const theory::Quality &q = theory::qualities()[i];
        json += std::string(i ? "," : "") + "{\"id\":" + quoted(q.id) + ",\"symbol\":" + quoted(q.symbol) + ",\"name\":" + quoted(q.name)
            + ",\"advanced\":" + (q.advanced ? "true" : "false") + "}";
    }
    return json + "]}";
}

// "note quality" as a puzzle, or false
bool puzzleOf(const std::string &text, std::string *note, const theory::Quality **quality)
{
    std::istringstream in(text);
    std::string id;
    in >> *note >> id;
    *quality = theory::quality(id);
    return *quality && theory::pitchClass(*note) >= 0;
}

std::string solutionJson(const std::string &note, const theory::Quality &quality)
{
    const theory::Grid grid = theory::solve(note, quality);
    std::string json = "{\"note\":" + quoted(note) + ",\"quality\":" + quoted(quality.id) + ",\"columns\":[";
    for (int c = 0; c < 4; c++) {
        json += c ? ",[" : "[";
        for (int p = 0; p < 4; p++) {
            json += (p ? "," : "") + quoted(grid.columns[c][p]);
        }
        json += "]";
    }
    json += "],\"chords\":[";
    for (int c = 0; c < 4; c++) {
        json += (c ? "," : "") + quoted(grid.chords[c]);
    }
    return json + "]}";
}

std::string marksJson(const std::string &note, const theory::Quality &quality, std::istream &written)
{
    const theory::Grid grid = theory::solve(note, quality);
    std::string json = "{\"marks\":[";
    for (int square = 0; square < SQUARES; square++) {
        std::string text;
        written >> text;
        std::string mark;
        if (!text.empty() && text != "-") {
            switch (theory::mark(text, grid.columns[square / 4][square % 4])) {
            case theory::Mark::Right:
                mark = "right";
                break;
            case theory::Mark::Enharmonic:
                mark = "enharmonic";
                break;
            case theory::Mark::Wrong:
                mark = "wrong";
                break;
            }
        }
        json += (square ? "," : "") + quoted(mark);
    }
    return json + "]}";
}

// "square\nx,y x,y …\n…": the square, and its strokes
std::vector<handwriting::Stroke> strokesOf(const std::string &text, int *square)
{
    std::istringstream in(text);
    std::string line;
    std::getline(in, line);
    *square = std::atoi(line.c_str());
    std::vector<handwriting::Stroke> strokes;
    while (std::getline(in, line)) {
        handwriting::Stroke stroke;
        std::istringstream points(line);
        for (std::string point; points >> point;) {
            const size_t comma = point.find(',');
            if (comma != std::string::npos) {
                stroke.push_back({ std::strtof(point.c_str(), nullptr), std::strtof(point.c_str() + comma + 1, nullptr) });
            }
        }
        if (!stroke.empty()) {
            strokes.push_back(stroke);
        }
    }
    return strokes;
}

} // namespace

int main(int argc, char *argv[])
{
    if (argc < 2) {
        std::cerr << "Usage: " << argv[0] << " <appload socket path>" << std::endl;
        return 1;
    }

    appload::Connection appload;
    if (!appload.connect(argv[1])) {
        perror("connect");
        return 1;
    }

    // The pen's strokes, once the frontend gave the screen's size
    rmpen::StrokeReader pen;
    // The handwriting reader, loaded the first time a square is read
    GlyphNet glyphs;
    const handwriting::ChordReader reader([&](const std::vector<handwriting::Stroke> &glyph) { return glyphs.classify(glyph); });

    appload::Message message;
    while (true) {
        pollfd fds[2] = { { appload.fd(), POLLIN, 0 }, { pen.fd(), POLLIN, 0 } };
        if (poll(fds, 2, -1) < 0) {
            if (errno == EINTR) {
                continue;
            }
            break;
        }
        if (pen.fd() != -1 && (fds[1].revents & POLLIN)) {
            pen.read([&](const rmpen::Stroke &stroke) { appload.send(MSG_STROKE, strokeJson(stroke)); });
        }
        if (!(fds[0].revents & (POLLIN | POLLHUP | POLLERR))) {
            continue;
        }
        if (!appload.receive(&message)) {
            break;
        }
        switch (message.type) {
        case appload::MSG_TERMINATE:
            return 0;
        case appload::MSG_NEW_FRONTEND:
            appload.send(MSG_READY, readyJson());
            break;
        case MSG_SCREEN: {
            int width = 0, height = 0;
            std::istringstream(message.contents) >> width >> height;
            if (pen.fd() == -1 && width > 0 && height > 0 && !pen.open(width, height)) {
                std::cerr << "No pen digitizer found" << std::endl;
            }
            break;
        }
        case MSG_SOLVE: {
            std::string note;
            const theory::Quality *quality;
            if (puzzleOf(message.contents, &note, &quality)) {
                appload.send(MSG_SOLUTION, solutionJson(note, *quality));
            }
            break;
        }
        case MSG_CHECK: {
            std::istringstream in(message.contents);
            std::string puzzle;
            std::getline(in, puzzle);
            std::string note;
            const theory::Quality *quality;
            if (puzzleOf(puzzle, &note, &quality)) {
                appload.send(MSG_MARKS, marksJson(note, *quality, in));
            }
            break;
        }
        case MSG_READ: {
            int square = -1;
            const std::vector<handwriting::Stroke> strokes = strokesOf(message.contents, &square);
            if (!glyphs.loaded() && !glyphs.load("backend/glyphs.dat")) {
                appload.send(MSG_ERROR, "Handwriting recognition is missing (backend/glyphs.dat)");
                appload.send(MSG_NOTE, "{\"square\":" + std::to_string(square) + ",\"note\":\"\"}");
                break;
            }
            const std::string note = reader.readNote(strokes);
            appload.send(MSG_NOTE, "{\"square\":" + std::to_string(square) + ",\"note\":" + quoted(note) + "}");
            break;
        }
        default:
            std::cerr << "Unknown message type " << message.type << std::endl;
        }
    }
    return 0;
}
