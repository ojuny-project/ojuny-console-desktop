{ ... }:
{
  flake.modules.nixos.ojuny-console =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      config = lib.mkIf config.desktop.ojuny.console.enable {
        nixpkgs.overlays = [
          (final: prev: {
            gamescope = prev.callPackage ../../packages/gamescope { gamescope = prev.gamescope; };
          })
        ];

        programs.gamescope.enable = true;
        hardware.graphics.enable = lib.mkDefault true;
        hardware.graphics.enable32Bit = lib.mkDefault pkgs.stdenv.hostPlatform.isx86_64;
      };
    };
}
