{ self, ... }:
{
  perSystem =
    { pkgs, ... }:
    let
      colorLib = import ../../lib/theme-colors.nix { inherit (pkgs) lib; };

      session = (pkgs.callPackage ../../packages/console-session { }) { };
    in
    {
      packages = {
        ojuny-console-session = session;
        ojuny-console-theme = (pkgs.callPackage ../../packages/millennium-theme { }) {
          colors = colorLib.palette;
        };
        ojuny-console-shortcut = pkgs.callPackage ../../packages/steam-shortcut { };
        test-vm-session = import ../../tests/vm-session.nix {
          inherit pkgs;
          module = self.nixosModules.default;
        };
        default = session;
      };
    };
}
