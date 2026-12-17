{ self, inputs, ... }:
{
  perSystem =
    { pkgs, system, ... }:
    let
      colorLib = import ../../lib/theme-colors.nix { inherit (pkgs) lib; };

      session = (pkgs.callPackage ../../packages/console-session { }) { };

      runnerPkgs = (import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      }).extend inputs.millennium.overlays.default;

      runnerThemeCss = pkgs.writeText "ojuny-console-runner.css" (
        colorLib.mkCss colorLib.palette colorLib.palette.base0D
        + colorLib.mkWebkitCss colorLib.palette colorLib.palette.base0D
      );

      runner = runnerPkgs.callPackage ../../packages/console-runner {
        steam = runnerPkgs.millennium-steam;
        themeCss = runnerThemeCss;
      };
    in
    {
      packages = {
        default = runner;
        ojuny-console-session = session;
        ojuny-console-theme = (pkgs.callPackage ../../packages/millennium-theme { }) {
          colors = colorLib.palette;
        };
        ojuny-console-shortcut = pkgs.callPackage ../../packages/steam-shortcut { };
        test-vm-session = import ../../tests/vm-session.nix {
          inherit pkgs;
          module = self.nixosModules.default;
        };
      };
    };
}
