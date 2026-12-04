{ pkgs, lib }:
let
  session = (import ../lib/mk-session.nix { inherit lib pkgs; }) {
    name = "ojuny-console";
    comment = "session fixture";
    exec = "/bin/true";
  };
in
# INVENTORY: session.7.1
# INVENTORY: session.7.3
assert lib.assertMsg (
  session.providedSessions == [ "ojuny-console" ]
) "session package must provide only the ojuny-console session";
pkgs.runCommand "check-ojuny-console-session" { } ''
  # INVENTORY: session.6.1
  test -f ${session}/share/wayland-sessions/ojuny-console.desktop
  test ! -e ${session}/share/wayland-sessions/steam.desktop
  grep -q 'Exec=/bin/true' ${session}/share/wayland-sessions/ojuny-console.desktop
  touch $out
''
