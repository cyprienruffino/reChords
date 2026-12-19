// Checks the chords' spelling: a few by hand, then every puzzle's grid
// against the qualities' intervals.
#include "theory.h"

#include <cstdio>
#include <string>

using namespace theory;

static int failures = 0;

static void expect(bool ok, const std::string &what)
{
    if (!ok) {
        std::printf("FAIL: %s\n", what.c_str());
        failures++;
    }
}

static std::string column(const Grid &grid, int c)
{
    std::string text;
    for (const std::string &note : grid.columns[c]) {
        text += (text.empty() ? "" : " ") + note;
    }
    return text;
}

static void expectColumn(const std::string &note, const char *quality, int c, const std::string &expected)
{
    const std::string got = column(solve(note, *theory::quality(quality)), c);
    expect(got == expected, note + " " + quality + " column " + std::to_string(c) + ": got " + got + ", expected " + expected);
}

int main()
{
    // The Android ChordSquares' screenshot, D half-diminished; but D as the fifth is
    // G#'s flat fifth
    expectColumn("D", "m7b5", 0, "D F Ab C");
    expectColumn("D", "m7b5", 1, "B D F A");
    expectColumn("D", "m7b5", 2, "G# B D F#");
    expectColumn("D", "m7b5", 3, "E G Bb D");
    expect(solve("D", *quality("m7b5")).chords[2] == "G#ø7", "D m7b5's third chord is G#ø7");

    expectColumn("C", "maj7", 0, "C E G B");
    expectColumn("C", "maj7", 3, "Db F Ab C");
    expectColumn("F#", "7", 1, "D F# A C");
    expectColumn("Eb", "m7", 2, "Ab Cb Eb Gb");
    expectColumn("C", "mmaj7", 0, "C Eb G B");
    // A real 7#5, which the Android ChordSquares had as a major 7th #5
    expectColumn("C", "aug7", 0, "C E G# Bb");
    expectColumn("C", "aug7", 1, "Ab C E Gb");
    expectColumn("C", "aug7", 2, "Fb Ab C Ebb");
    expectColumn("Ab", "dim7", 0, "Ab Cb Ebb Gbb");
    expectColumn("F#", "dim7", 3, "G## B# D# F#");
    expectColumn("B", "aug7", 2, "Eb G B Db");

    // Every puzzle: the note where it's given, each chord's notes a third
    // apart by letter, at the quality's intervals, with at most a double
    // accidental
    const std::string letters = "CDEFGAB";
    for (const Quality &q : qualities()) {
        for (const std::string &note : puzzleNotes()) {
            const Grid grid = solve(note, q);
            for (int c = 0; c < 4; c++) {
                const auto &chord = grid.columns[c];
                const std::string what = note + " " + q.id + " column " + std::to_string(c) + " (" + column(grid, c) + ")";
                expect(chord[c] == note, what + ": the note isn't in its place");
                const int root = pitchClass(chord[0]);
                for (int p = 0; p < 4; p++) {
                    expect(pitchClass(chord[p]) >= 0, what + ": " + chord[p] + " isn't a note");
                    expect((root + q.semitones[p]) % 12 == pitchClass(chord[p]), what + ": wrong interval at " + std::to_string(p));
                    const int letter = int(letters.find(chord[p][0]));
                    expect(letter == (int(letters.find(chord[0][0])) + 2 * p) % 7, what + ": wrong letter at " + std::to_string(p));
                }
                expect(grid.chords[c] == chord[0] + q.symbol, what + ": chord name " + grid.chords[c]);
            }
        }
    }

    expect(mark("G#", "G#") == Mark::Right, "G# is G#");
    expect(mark("Ab", "G#") == Mark::Enharmonic, "Ab sounds like G#");
    expect(mark("Cb", "B") == Mark::Enharmonic, "Cb sounds like B");
    expect(mark("A", "G#") == Mark::Wrong, "A isn't G#");
    expect(mark("", "G#") == Mark::Wrong, "nothing isn't G#");

    if (failures) {
        std::printf("%d failure(s)\n", failures);
        return 1;
    }
    std::printf("theory: all passed\n");
    return 0;
}
