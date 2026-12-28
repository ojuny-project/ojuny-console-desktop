{ self, inputs, ... }:
{
  perSystem =
    { pkgs, system, ... }:
    let
      session = (pkgs.callPackage ../../packages/console-session { }) { };

      runnerPkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };

      runner = runnerPkgs.callPackage ../../packages/console-runner (
        pkgs.lib.optionalAttrs (system != "x86_64-linux") { steam = null; }
      );
    in
    {
      packages = {
        default = runner;
        ojuny-console-session = session;
        ojuny-console-shortcut = pkgs.callPackage ../../packages/steam-shortcut { };
        test-vm-session = import ../../tests/vm-session.nix {
          inherit pkgs;
          module = self.nixosModules.default;
        };
      };
    };
}
