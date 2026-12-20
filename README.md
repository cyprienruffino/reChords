# reChords

Learning jazz seventh chords on the reMarkable Paper Pro and Paper Pro Move,
by writing them with the pen. An [AppLoad](https://github.com/asivery/rm-appload)
app, remade from the [Android ChordSquares](https://github.com/cyprienruffino/ChordSquares).

Pick a note and a chord quality: the grid asks for the four chords that hold
that note, as their root, 3rd, 5th or 7th. With D and ø7, the columns are
Dø7, Bø7, G♯ø7 and Eø7. Each column is a chord, its notes going up from the
root (1) to the seventh (7); the note given sits where it belongs.

- **Write the notes in the squares** with the pen: a letter, then ♭ as a
  small b, ♯ as #, or two of them. A square is read a moment after the pen
  leaves it. A tap on a square (pen or finger) opens it in a note picker, to
  correct a misread note or to answer without writing; the eraser empties it.
- **Check** marks each square: ✓ right, ≈ the right sound but spelled
  otherwise (C♭ where B is wanted), ✗ wrong. Spelling counts: in G♯ø7 the
  third is B, the fifth D.
- **Solution** fills in the grid and names the chords; **Clear** empties it;
  **Random** picks a puzzle.
- Qualities: Δ7, -7 and 7, and with **More…** -Δ7, ø7, °7 and +7 (7♯5).

## With reNix

[reNix](https://github.com/cyprienruffino/reNix) builds and installs it, from
its `package.nix`. In your config's flake inputs:

```nix
rechords = { url = "git+https://github.com/cyprienruffino/reChords?submodules=1"; flake = false; };
```

and in its home-manager configuration:

```nix
remarkable.appload.apps.rechords.src = inputs.rechords;
```

## Building

The helpers (native ink, the pen's strokes) are the
[xochitl-helpers](https://github.com/cyprienruffino/xochitl-helpers) submodule:
clone with `git clone --recursive`, or run `git submodule update --init`.

In the [nix-remarkable-sdk](https://github.com/cyprienruffino/nix-remarkable-sdk)
dev shell (`nix develop`):

```sh
# On the PC, with the tests, at the Paper Pro Move's resolution
cmake -B build-pc -G Ninja && cmake --build build-pc && ctest --test-dir build-pc
cmake --install build-pc --prefix dist-pc/rechords
appload-run dist-pc/rechords          # --size pro for the Paper Pro

# On the tablet
cmake -B build-rm -G Ninja -DCMAKE_TOOLCHAIN_FILE=$RM_TOOLCHAIN_FILE && cmake --build build-rm
cmake --install build-rm --prefix dist/rechords
rm-deploy dist/rechords
rm-logs rechords
```

then tap Reload in AppLoad's menu. On a PC the mouse writes, and taps.

## How it works

- `ui/`: the QML frontend, which has the game. `NativeInk.qml` (from xochitl-helpers) lets the pen
  write at native speed with xochitl's own ink (it needs the xochitl-helpers
  xovi extension, and falls back to the mouse elsewhere).
- `backend/`: the backend process. It records the pen's strokes
  (xochitl-helpers' `pen_strokes.h`: xochitl draws the ink but doesn't give the strokes to
  apps), reads the notes written (`handwriting/`), and spells the chords
  (`theory.cpp`).
- `handwriting/` and `data/glyphs.dat` are
  [reScoreable](https://github.com/cyprienruffino/reScoreable)'s chord symbol
  reader and its trained network, with a reading mode for single notes added.
- `tests/`: the chords of every puzzle, and the note reader.

## Licence

GPL-3.0 ([LICENSE](LICENSE)), as reScoreable, whose handwriting reader it uses.
