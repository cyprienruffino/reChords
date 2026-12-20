# reChords: jazz seventh chords, written with the pen.
#
# For reNix (https://github.com/cyprienruffino/reNix), which calls it with
# callPackage: mkAppLoadApp is reNix's builder of AppLoad apps, and src this
# repo, as the config's flake input. The result is the app's folder.
{ mkAppLoadApp, src, ... }:

mkAppLoadApp {
  inherit src;
  doCheck = true;
}
