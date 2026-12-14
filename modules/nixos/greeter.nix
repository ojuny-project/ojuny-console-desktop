{ inputs, ... }:
{
  flake.modules.nixos.ojuny-console =
    { config, lib, pkgs, ... }:
    {
      imports = [ inputs.dux-greeter.nixosModules.default ];
      config = lib.mkIf config.desktop.ojuny.console.enable {
        programs.dms-greeter = {
          enable = true;
          compositor = {
            name = "sway";
            package = pkgs.sway;
          };
        };
      };
    };
}
