#include "theory.h"

namespace theory {

namespace {

const std::string LETTERS = "CDEFGAB";
constexpr int LETTER_SEMITONES[7] = { 0, 2, 4, 5, 7, 9, 11 };

int modulo(int x, int m)
{
    return ((x % m) + m) % m;
}

// "", "b", "#", "bb", "##" as semitones, or a value past ±2 if it isn't one
int accidentalOf(const std::string &accidental)
{
    if (accidental.empty()) {
        return 0;
    }
    if (accidental == "b" || accidental == "bb") {
        return -int(accidental.size());
    }
    if (accidental == "#" || accidental == "##") {
        return int(accidental.size());
    }
    return 99;
}

std::string accidentalText(int semitones)
{
    return semitones < 0 ? std::string(-semitones, 'b') : std::string(semitones, '#');
}

} // namespace

const std::vector<Quality> &qualities()
{
    static const std::vector<Quality> list = {
        { "maj7", "Δ7", "major 7th", false, { 0, 4, 7, 11 } },
        { "m7", "-7", "minor 7th", false, { 0, 3, 7, 10 } },
        { "7", "7", "dominant 7th", false, { 0, 4, 7, 10 } },
        { "mmaj7", "-Δ7", "minor major 7th", true, { 0, 3, 7, 11 } },
        { "m7b5", "ø7", "half-diminished", true, { 0, 3, 6, 10 } },
        { "dim7", "°7", "diminished 7th", true, { 0, 3, 6, 9 } },
        { "aug7", "+7", "augmented 7th", true, { 0, 4, 8, 10 } },
    };
    return list;
}

const Quality *quality(const std::string &id)
{
    for (const Quality &q : qualities()) {
        if (q.id == id) {
            return &q;
        }
    }
    return nullptr;
}

const std::vector<std::string> &puzzleNotes()
{
    static const std::vector<std::string> list = { "C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B" };
    return list;
}

int pitchClass(const std::string &note)
{
    if (note.empty() || LETTERS.find(note[0]) == std::string::npos) {
        return -1;
    }
    const int accidental = accidentalOf(note.substr(1));
    if (accidental < -2 || accidental > 2) {
        return -1;
    }
    return modulo(LETTER_SEMITONES[LETTERS.find(note[0])] + accidental, 12);
}

std::string chordTone(const std::string &note, int given, int place, const Quality &quality)
{
    const int letter = int(LETTERS.find(note[0]));
    // Root, third, fifth, seventh: 0, 2, 4, 6 letters above the root
    const int toneLetter = modulo(letter + 2 * (place - given), 7);
    const int root = pitchClass(note) - quality.semitones[given];
    const int pitch = modulo(root + quality.semitones[place], 12);
    // The accidental to get there from the letter, between -6 and 5
    const int accidental = modulo(pitch - LETTER_SEMITONES[toneLetter] + 6, 12) - 6;
    return LETTERS[toneLetter] + accidentalText(accidental);
}

Grid solve(const std::string &note, const Quality &quality)
{
    Grid grid;
    for (int given = 0; given < 4; given++) {
        for (int place = 0; place < 4; place++) {
            grid.columns[given][place] = place == given ? note : chordTone(note, given, place, quality);
        }
        grid.chords[given] = grid.columns[given][0] + quality.symbol;
    }
    return grid;
}

Mark mark(const std::string &written, const std::string &answer)
{
    if (written == answer) {
        return Mark::Right;
    }
    const int pitch = pitchClass(written);
    return pitch >= 0 && pitch == pitchClass(answer) ? Mark::Enharmonic : Mark::Wrong;
}

} // namespace theory
