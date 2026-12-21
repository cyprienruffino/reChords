# reChords

Learn jazz seventh chords by writing them with the pen, on the reMarkable
Paper Pro and Paper Pro Move. An [AppLoad](https://github.com/asivery/rm-appload)
app, after the Android game
[ChordSquares](https://github.com/cyprienruffino/ChordSquares).

## How to play

Pick a note and a chord quality: the grid asks for the four chords that
contain that note, as their root, 3rd, 5th or 7th. With D and ø7, the
columns are Dø7, Bø7, G♯ø7 and Eø7. Each column is a chord, from its root
(1) up to its seventh (7), with the given note already in place.

- **Write the notes in the squares** with the pen: a letter, then ♭ as a
  small b and ♯ as #, once or twice. A square is read a moment after the
  pen leaves it. Tapping a square opens a note picker, to fix a misread
  note or answer without writing; the eraser empties it.
- **Check** marks each square: ✓ right, ≈ the right sound but spelled
  otherwise (C♭ where B is wanted), ✗ wrong. Spelling counts: in G♯ø7 the
  third is B, the fifth D.
- **Solution** fills in the grid and names the chords, **Clear** empties
  it, **Random** picks a puzzle.
- Qualities: Δ7, -7 and 7, and with **More…** -Δ7, ø7, °7 and +7 (7♯5).

## Installing

The tablet needs [xovi](https://github.com/asivery/xovi) and AppLoad. For
writing at the pen's native speed, it also needs
[xochitl-helpers](https://github.com/cyprienruffino/xochitl-helpers)' xovi
extension; without it, writing still works, drawn more slowly.

To install the latest release from a PC, with the tablet in developer mode
and connected over USB (or replace `10.11.99.1` with its address on Wi-Fi):

```sh
curl -L https://github.com/cyprienruffino/reChords/releases/latest/download/rechords-aarch64.tar.gz | ssh root@10.11.99.1 'tar -xzf - -C /home/root/xovi/exthome/appload/'
```

then tap **Reload** in AppLoad's menu. To update, run it again with the app
closed. SSH asks for the tablet's password, shown in its settings on the
*Copyrights and licenses* page.

Or, with [reNix](https://github.com/cyprienruffino/reNix), add the repo to
your configuration's flake inputs:

```nix
rechords = { url = "git+https://github.com/cyprienruffino/reChords?submodules=1"; flake = false; };
```

and the app to its home-manager configuration:

```nix
remarkable.appload.apps.rechords.src = inputs.rechords;
```

## Building

Clone with its submodule (`git clone --recursive`), then, in the dev shell
of [reNix-devtools](https://github.com/cyprienruffino/reNix-devtools)
(`nix develop github:cyprienruffino/reNix-devtools`):

```sh
# For the PC, with the tests
cmake -B build-pc -G Ninja && cmake --build build-pc && ctest --test-dir build-pc
cmake --install build-pc --prefix dist-pc/rechords
appload-run dist-pc/rechords          # --size pro for the Paper Pro's screen

# For the tablet
cmake -B build-rm -G Ninja -DCMAKE_TOOLCHAIN_FILE=$RM_TOOLCHAIN_FILE && cmake --build build-rm
cmake --install build-rm --prefix dist/rechords
rm-deploy dist/rechords
```

On a PC, the mouse writes and taps.

## How it works

- `ui/`, the QML frontend, has the game. It writes with xochitl's own ink
  (xochitl-helpers' `NativeInk.qml`).
- `backend/` records the pen's strokes from the digitizer, reads the notes
  written in them (`handwriting/`), and spells the chords (`theory.cpp`).
- The handwriting reader and its trained network (`data/glyphs.dat`) come
  from [reScoreable](https://github.com/cyprienruffino/reScoreable)'s chord
  reader, with a mode for single notes.
- `tests/` checks every puzzle's chords and the note reader.

## Licence

GPL-3.0 ([LICENSE](LICENSE)), like reScoreable, whose handwriting reader it
uses.
