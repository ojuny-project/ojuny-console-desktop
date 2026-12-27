{
  pkgs,
  lib,
  module,
}:
let
  fakeSteam = pkgs.callPackage (
    {
      stdenv,
      extraEnv ? { },
      ...
    }:
    stdenv.mkDerivation {
      pname = "fake-steam";
      version = "0";

      dontUnpack = true;

      installPhase = ''
        mkdir -p "$out/bin"
        touch "$out/bin/steam"
        chmod +x "$out/bin/steam"
      '';
    }
  ) { };

  system = lib.nixosSystem {
    system = pkgs.stdenv.hostPlatform.system;
    modules = [
      module
      {
        system.stateVersion = "26.05";

        fileSystems."/" = {
          device = "/dev/vda1";
          fsType = "ext4";
        };

        desktop.ojuny.console = {
          enable = true;
          steam.package = fakeSteam;
        };
      }
    ];
  };

  session = builtins.head system.config.services.displayManager.sessionPackages;
  desktopFile = "${session}/share/wayland-sessions/ojuny-console.desktop";
  gamescope = system.pkgs.gamescope;
  gamescopePatchApplied = lib.any (
    patch: lib.hasInfix "GAMESCOPE_NVIDIA_COMPOSITE_ALPHA" (builtins.readFile patch)
  ) (gamescope.patches or [ ]);
  gamescopeCursorPatchApplied = lib.any (
    patch: lib.hasInfix "XQueryPointer" (builtins.readFile patch)
  ) (gamescope.patches or [ ]);
in
assert lib.assertMsg gamescopePatchApplied
  "console gamescope must include the NVIDIA alpha composition patch";
assert lib.assertMsg gamescopeCursorPatchApplied
  "console gamescope must include the XTest cursor sprite patch";
pkgs.runCommand "check-ojuny-console-nixos-session" { } ''
  # INVENTORY: nixos.2.5
  grep -F 'Comment=Ojuny Console (Steam Big Picture)' ${desktopFile}
  grep -E '^Exec=.*/bin/ojuny-console-session$' ${desktopFile}
  grep -F 'DesktopNames=gamescope;' ${desktopFile}
  grep -F 'Type=Application' ${desktopFile}
  touch $out
''
