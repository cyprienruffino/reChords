// The chords of the game: seventh chords, spelled as written in jazz.
//
// A puzzle is a note and a chord quality. Its grid has a column for each
// place the note can have in a chord of that quality (its root, third,
// fifth or seventh), and in each column the four notes of that chord.
#pragma once

#include <array>
#include <string>
#include <vector>

namespace theory {

struct Quality {
    std::string id;     // "maj7", "m7", "7", "mmaj7", "m7b5", "dim7", "aug7"
    std::string symbol; // as jazz charts write it: "Δ7", "-7", "7", "-Δ7", "ø7", "°7", "+7"
    std::string name;   // in words, "major 7th"…
    bool advanced;      // not in the basic set (major 7th, minor 7th, dominant 7th)
    std::array<int, 4> semitones; // above the root: of the root, third, fifth and seventh
};

const std::vector<Quality> &qualities();
// The quality with this id, or null
const Quality *quality(const std::string &id);

// The notes a puzzle starts from: the twelve, as usually spelled
const std::vector<std::string> &puzzleNotes();

// A note's letter and accidental: "C", "Bb", "F#", "Ebb", "G##"; and its
// pitch class, 0 to 11 from C, or -1 if it isn't one
int pitchClass(const std::string &note);

// The note at a place of a chord (0 root, 1 third, 2 fifth, 3 seventh)
// whose given place holds this note: its letter is the right number of
// letters away, its accidental what the quality needs
std::string chordTone(const std::string &note, int given, int place, const Quality &quality);

struct Grid {
    // columns[c][p]: in the chord where the note is at place c, the note at place p
    std::array<std::array<std::string, 4>, 4> columns;
    // The chords, by root and quality ("G#ø7")
    std::array<std::string, 4> chords;
};

Grid solve(const std::string &note, const Quality &quality);

// How a note written in a square compares with the answer
enum class Mark {
    Right,
    Enharmonic, // the right sound, spelled otherwise (Ab for G#)
    Wrong,
};
Mark mark(const std::string &written, const std::string &answer);

} // namespace theory
