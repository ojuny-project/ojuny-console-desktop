{ self, ... }:
{
  flake.modules.homeManager.ojuny-console =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      cfg = config.desktop.ojuny.console;

      steamPackage =
        if cfg.steam.package != null then
          cfg.steam.package
        else
          pkgs.steam;

      sessionConfig = import ../../lib/session-config.nix { inherit lib cfg; };

      steamWebhelperShim =
        if pkgs.stdenv.hostPlatform.isLinux && pkgs.stdenv.hostPlatform.isx86_64 then
          pkgs.callPackage ../../packages/steam-nvtfp { }
        else
          null;

      sessionWrapper = (pkgs.callPackage ../../packages/console-session { }) {
        name = "ojuny-console-session";
        steam = steamPackage;
        steamArgs = cfg.session.steamArgs ++ cfg.steam.extraArgs;
        gamescopeArgs = sessionConfig.gamescopeArgs;
        sessionEnv = sessionConfig.environment;
        inherit steamWebhelperShim;
        recoveryCommand = cfg.session.recoveryCommand;
      };

      session = (import ../../lib/mk-session.nix { inherit lib pkgs; }) {
        name = cfg.session.name;
        comment = "Ojuny Console (Steam Big Picture, Home Manager)";
        exec = "${sessionWrapper}/bin/ojuny-console-session";
      };
    in
    {
      imports = [ self.modules.homeManager.ojuny-console-options ];

      config = lib.mkIf cfg.enable {
        home.packages = [
          pkgs.gamescope
          steamPackage
        ];

        home.file.".local/share/wayland-sessions/${cfg.session.name}.desktop".source =
          "${session}/share/wayland-sessions/${cfg.session.name}.desktop";

        home.sessionVariables =
          lib.optionalAttrs (cfg.audio.sink != null) { PULSE_SINK = cfg.audio.sink; }
          // lib.optionalAttrs (cfg.audio.channelLayout != null) {
            PULSE_CHANNEL_MAP = cfg.audio.channelLayout;
          }
          // {
            NIXOS_OZONE_WL = "1";
          };

        assertions = [
          {
            assertion = cfg.session.name != "steam";
            message = "desktop.ojuny.console.session.name must not be \"steam\"; that session id belongs to steam.desktop.";
          }
        ];
      };
    };
}
