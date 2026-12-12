{
  description = "ojuny-console-desktop checks CI target";

  inputs.target.url = "path:../..";
  inputs.nixpkgs.follows = "target/nixpkgs";

  outputs =
    { self, target, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      mkFull =
        system:
        let
          pkgs = import nixpkgs { inherit system; };
          lib = pkgs.lib;
          checks =
            (target.checks.${system} or { })
            // import ../../tests/light-nix/checks.nix {
              self = target;
              inherit pkgs lib;
            }
            // {
              # INVENTORY: flake.12.1
              # INVENTORY: flake.12.2
              session = import ../../tests/session.nix { inherit pkgs lib; };
              theme = import ../../tests/theme.nix { inherit pkgs lib; };
              theme-config = import ../../tests/theme-config.nix { inherit pkgs; };
              steam-shortcut = import ../../tests/steam-shortcut.nix { inherit pkgs; };
              settings-python = import ../../tests/settings-python.nix { inherit pkgs; };
              settings-import = import ../../tests/settings-import.nix {
                inherit pkgs;
                settings = target.packages.${system}.ojuny-console-settings;
              };
              annotation-check = import ../../tests/annotation-check.nix {
                inherit pkgs lib;
                annotationCheck = target.lib.annotationCheck {
                  inherit pkgs;
                  files = [
                    (builtins.path {
                      path = ../../tests/fixtures/annotations-good.nix;
                      name = "annotations-good.nix";
                    })
                  ];
                };
              };
              nixos-session = import ../../tests/nixos-session.nix {
                inherit pkgs;
                lib = nixpkgs.lib;
                module = target.nixosModules.default;
              };
              option-annotation-placement = import ../../tests/annotation-placement.nix {
                inherit pkgs lib;
              };
            };
        in
        pkgs.linkFarm "ojuny-console-desktop-checks-full-${system}" (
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
