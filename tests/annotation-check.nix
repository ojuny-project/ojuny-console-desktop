{
  pkgs,
  lib,
  annotationCheck,
}:
pkgs.runCommand "check-ojuny-console-annotation-check"
  {
    nativeBuildInputs = [ pkgs.python3 ];
  }
  ''
    # INVENTORY: flake.4.2
    test -e ${annotationCheck}

    # INVENTORY: flake.4.3
    if python3 ${../lib/annotation-gate.py} ${./fixtures/annotations-bad-list.nix} 2> "$TMPDIR/bad-list.err"; then
      echo "annotation gate accepted annotations-bad-list.nix" >&2
      exit 1
    fi
    grep -F '@option is inside a list literal' "$TMPDIR/bad-list.err"
    grep -F 'an annotation only binds to a plain attribute set' "$TMPDIR/bad-list.err"

    touch $out
  ''
