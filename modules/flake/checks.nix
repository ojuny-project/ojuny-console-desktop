{ self, ... }:
{
  perSystem =
    {
      pkgs,
      lib,
      system,
      ...
    }:
    {
      checks = (import ../../tests/light-nix/checks.nix { inherit self pkgs lib; }) // {
        # INVENTORY: flake.12.1
        # INVENTORY: flake.12.2
        session = import ../../tests/session.nix { inherit pkgs lib; };
        theme = import ../../tests/theme.nix { inherit pkgs lib; };
        theme-config = import ../../tests/theme-config.nix { inherit pkgs; };
        steam-shortcut = import ../../tests/steam-shortcut.nix { inherit pkgs; };
        settings-python = import ../../tests/settings-python.nix { inherit pkgs; };
        settings-import = import ../../tests/settings-import.nix {
          inherit pkgs;
          settings = self.packages.${system}.ojuny-console-settings;
        };
        annotation-check = import ../../tests/annotation-check.nix {
          inherit pkgs lib;
          annotationCheck = self.lib.annotationCheck {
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
          inherit pkgs lib;
          module = self.nixosModules.default;
        };
        nixos-options-vm = import ../../tests/heavy-nix/flake-9-2.nix {
          inherit pkgs;
          module = self.nixosModules.default;
        };
      };
    };
}
