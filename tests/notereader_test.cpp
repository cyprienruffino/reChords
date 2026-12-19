// Checks reading notes with a stand-in classifier, as reScoreable's
// chordreader_test does: glyphs are small boxes, each "seen" as the classes
// written for it.
#include "handwriting/chordreader.h"

#include <algorithm>
#include <cctype>
#include <cmath>
#include <cstdio>
#include <map>
#include <string>

using namespace handwriting;

static int failures = 0;

// What the stand-in classifier sees, by the glyph's left edge
static std::map<int, std::map<std::string, float>> seen;

static std::vector<float> classify(const std::vector<Stroke> &strokes)
{
    float left = 1e9;
    for (const Stroke &stroke : strokes) {
        for (const Point &p : stroke) {
            left = std::min(left, p.x);
        }
    }
    const std::map<std::string, float> &likely = seen[int(std::lround(left))];
    std::vector<float> out;
    float rest = 1;
    for (const auto &[name, p] : likely) {
        rest -= p;
    }
    for (const std::string &name : classes()) {
        const auto found = likely.find(name);
        out.push_back(std::log(found != likely.end() ? found->second : std::max(0.001f, rest) / classes().size()));
    }
    return out;
}

using Glyphs = std::vector<std::map<std::string, float>>;

// The strokes of glyphs written side by side, each a box
static std::vector<Stroke> write(const Glyphs &glyphs)
{
    seen.clear();
    std::vector<Stroke> strokes;
    float x = 20;
    for (const auto &likely : glyphs) {
        const float h = 26, w = 16, y = 80;
        strokes.push_back({ { x, y - h }, { x + w, y - h }, { x + w, y }, { x, y } });
        seen[int(std::lround(x))] = likely;
        x += 24;
    }
    return strokes;
}

static Glyphs sure(const std::string &text)
{
    Glyphs out;
    for (char c : text) {
        out.push_back({ { std::string(1, c), 0.9f } });
    }
    return out;
}

static void check(const std::string &got, const std::string &expected, const char *what)
{
    if (got != expected) {
        std::printf("FAIL: %s: got \"%s\", expected \"%s\"\n", what, got.c_str(), expected.c_str());
        failures++;
    }
}

int main()
{
    const ChordReader reader(classify);
    check(reader.readNote(write(sure("C"))), "C", "a letter");
    check(reader.readNote(write(sure("Bb"))), "Bb", "a flat");
    check(reader.readNote(write(sure("F#"))), "F#", "a sharp");
    check(reader.readNote(write(sure("Ebb"))), "Ebb", "a double flat");
    check(reader.readNote(write(sure("G##"))), "G##", "a double sharp");
    check(reader.readNote({}), "", "nothing");
    // An A, then a glyph more like a 6 than a b: there's no A6 note
    check(reader.readNote(write({ { { "A", 0.9f } }, { { "6", 0.5f }, { "b", 0.3f } } })), "Ab", "a misread flat");
    // A small m isn't a note: the likeliest note is read
    check(reader.readNote(write({ { { "D", 0.9f } }, { { "m", 0.6f }, { "#", 0.2f } } })), "D#", "no suffixes");
    std::printf("%s\n", failures ? "FAILED" : "notereader: all passed");
    return failures ? 1 : 0;
}
