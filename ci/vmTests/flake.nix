{
  description = "ojuny-console-desktop VM tests CI target";

  inputs.target.url = "path:../..";
  inputs.nixpkgs.follows = "target/nixpkgs";

  outputs =
    { self, target, nixpkgs }:
    let
      # x86_64 only: the Steam VM fixture asserts that 32-bit graphics are
      # available, which nixpkgs supports on x86_64 exclusively.
      systems = [ "x86_64-linux" ];

      mkFull =
        system:
        let
          pkgs = import nixpkgs {
            inherit system;
            config.allowUnfree = true;
          };
          lib = pkgs.lib;
          checks = {
            nixos-options-vm = import ../../tests/heavy-nix/flake-9-2.nix {
              inherit pkgs;
              module = target.nixosModules.default;
            };
          };
        in
        pkgs.linkFarm "ojuny-console-desktop-vm-tests-full-${system}" (
          lib.mapAttrsToList (name: check: { inherit name; path = check; }) checks
        );
    in
    {
      hydraJobs = builtins.listToAttrs (
        map (system: {
          name = system;
          value = { full = mkFull system; };
        }) systems
      );
    };
}
