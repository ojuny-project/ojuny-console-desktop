{ pkgs, lib }:
pkgs.runCommand "check-option-annotation-placement"
  {
    nativeBuildInputs = [ pkgs.python3 ];
  }
  ''
    set +e
    # INVENTORY: flake.13.1
    # INVENTORY: gate.3.3
    # INVENTORY: flake.13.2
    python3 ${../lib/annotation-gate.py} ${./fixtures/annotations-good.nix}
    good=$?
    python3 ${../lib/annotation-gate.py} ${./fixtures/annotations-good-string.nix}
    good_string=$?
    # INVENTORY: flake.13.3
    python3 ${../lib/annotation-gate.py} ${./fixtures/annotations-bad-list.nix}
    bad_list=$?
    python3 ${../lib/annotation-gate.py} ${./fixtures/annotations-bad-mkmerge.nix}
    bad_mkmerge=$?
    set -e

    test "$good" -eq 0
    test "$good_string" -eq 0
    test "$bad_list" -ne 0
    test "$bad_mkmerge" -ne 0

    touch $out
  ''
