{ lib, ... }:
let
  defaults = import ./defaults.nix;

  inherit (lib) mkEnableOption mkOption types;

  powerActions = [
    "ignore"
    "poweroff"
    "reboot"
    "halt"
    "suspend"
    "hibernate"
    "hybrid-sleep"
    "suspend-then-hibernate"
    "lock"
    "kexec"
  ];
in
{
  options.desktop.ojuny.console = {
    enable = mkEnableOption "the Ojuny console session layer";

    autoLogin = {
      enable = mkEnableOption "automatic login for the console account";

      user = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Account that is logged in automatically.";
      };
    };

    steam = {
      package = mkOption {
        type = types.nullOr types.package;
        default = null;
        description = ''
          Steam package. Null selects millennium-steam when Millennium is
          enabled, otherwise pkgs.steam.
        '';
      };

      extraArgs = mkOption {
        type = types.listOf types.str;
        default = [ ];
        description = "Extra arguments passed to Steam in the console session.";
      };

      extraCompatPackages = mkOption {
        type = types.listOf types.package;
        default = [ ];
        description = "Additional Steam compatibility tools.";
      };

      remotePlay = mkOption {
        type = types.bool;
        default = false;
        description = "Open the Steam Remote Play firewall ports.";
      };
    };

    session = {
      name = mkOption {
        type = types.str;
        default = "ojuny-console";
        description = "Wayland session id and desktop file name.";
      };

      steamArgs = mkOption {
        type = types.listOf types.str;
        default = defaults.steamArgs;
        description = "Arguments passed to Steam by the session wrapper.";
      };

      extraGamescopeArgs = mkOption {
        type = types.listOf types.str;
        default = [ ];
        description = "Extra arguments appended to the gamescope command.";
      };

      recoveryCommand = mkOption {
        type = types.str;
        default = "";
        description = ''
          Command run when the gaming session exits with a non-zero status.
          Empty leaves recovery to the display manager.
        '';
      };
    };

    display = {
      hdr = mkOption {
        type = types.bool;
        default = false;
        description = "Enable gamescope HDR output.";
      };

      vrr = mkOption {
        type = types.bool;
        default = false;
        description = "Enable gamescope adaptive sync.";
      };

      hdrItmEnabled = mkOption {
        type = types.bool;
        default = false;
        description = "Enable gamescope SDR to HDR inverse tone mapping.";
      };

      sdrGamutWideness = mkOption {
        type = types.float;
        default = 1.0;
        description = "Gamescope SDR gamut wideness between 0 and 1.";
      };

      hdrSdrContentNits = mkOption {
        type = types.ints.between 0 10000;
        default = 400;
        description = "Luminance of SDR content in nits for gamescope HDR output.";
      };

      hdrItmSdrNits = mkOption {
        type = types.ints.between 0 1000;
        default = 100;
        description = "SDR input luminance in nits for gamescope inverse tone mapping.";
      };

      hdrItmTargetNits = mkOption {
        type = types.ints.between 0 10000;
        default = 1000;
        description = "Target HDR luminance in nits for gamescope inverse tone mapping.";
      };

      width = mkOption {
        type = types.ints.between 0 16384;
        default = 0;
        description = "Gamescope output width. Zero uses the display mode.";
      };

      height = mkOption {
        type = types.ints.between 0 16384;
        default = 0;
        description = "Gamescope output height. Zero uses the display mode.";
      };

      refresh = mkOption {
        type = types.ints.between 0 1000;
        default = 0;
        description = "Gamescope refresh rate. Zero uses the display mode.";
      };

      scaler = mkOption {
        type = types.enum [
          "auto"
          "integer"
          "fit"
          "fill"
          "stretch"
        ];
        default = "auto";
        description = "Gamescope upscaler type.";
      };

      filter = mkOption {
        type = types.enum [
          "linear"
          "nearest"
          "fsr"
          "nis"
          "pixel"
          "sgsr"
        ];
        default = "linear";
        description = "Gamescope upscaler filter.";
      };

      sharpness = mkOption {
        type = types.ints.between 0 20;
        default = 2;
        description = "Gamescope upscaler sharpness from 0 (maximum) to 20 (minimum).";
      };

      framerateLimit = mkOption {
        type = types.ints.between 0 1000;
        default = 0;
        description = "Gamescope framerate limit. Zero disables the limit.";
      };

      forceWindowsFullscreen = mkOption {
        type = types.bool;
        default = true;
        description = "Force windows inside gamescope to the full output size.";
      };

      immediateFlips = mkOption {
        type = types.bool;
        default = false;
        description = "Enable gamescope immediate flips.";
      };

      forceComposition = mkOption {
        type = types.bool;
        default = false;
        description = "Disable gamescope direct scan-out and always compose.";
      };

      forceOrientation = mkOption {
        type = types.enum [
          "normal"
          "left"
          "right"
          "upsidedown"
        ];
        default = "normal";
        description = "Gamescope output orientation.";
      };
    };

    audio = {
      sink = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "PipeWire or PulseAudio sink name exported as PULSE_SINK.";
      };

      channelLayout = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "Channel layout exported as PULSE_CHANNEL_MAP.";
      };
    };

    input = {
      steamHardware = mkOption {
        type = types.bool;
        default = true;
        description = "Enable Steam controller hardware support.";
      };

      extraUdevRules = mkOption {
        type = types.lines;
        default = "";
        description = "Additional udev rules for controllers and remotes.";
      };

      touchMode = mkOption {
        type = types.enum [
          "hover"
          "left"
          "right"
          "middle"
          "passthrough"
        ];
        default = "passthrough";
        description = "Gamescope default touch mode.";
      };

      xkb = {
        layout = mkOption {
          type = types.str;
          default = "us";
          description = "XKB layout exported as XKB_DEFAULT_LAYOUT.";
        };

        variant = mkOption {
          type = types.str;
          default = "";
          description = "XKB variant exported as XKB_DEFAULT_VARIANT.";
        };

        model = mkOption {
          type = types.str;
          default = "";
          description = "XKB model exported as XKB_DEFAULT_MODEL.";
        };

        options = mkOption {
          type = types.str;
          default = "";
          description = "XKB options exported as XKB_DEFAULT_OPTIONS.";
        };

        rules = mkOption {
          type = types.str;
          default = "";
          description = "XKB rules exported as XKB_DEFAULT_RULES.";
        };
      };

      mouseSensitivity = mkOption {
        type = types.float;
        default = 1.0;
        description = "Gamescope mouse sensitivity multiplier.";
      };

      forceGrabCursor = mkOption {
        type = types.bool;
        default = false;
        description = "Always use relative mouse mode in gamescope.";
      };

      extest = mkOption {
        type = types.bool;
        default = false;
        description = "Enable the extest library for Steam Input on Wayland.";
      };
    };

    power = {
      idleAction = mkOption {
        type = types.nullOr (types.enum powerActions);
        default = "ignore";
        description = "Logind idle action for the console account.";
      };

      idleDelay = mkOption {
        type = types.int;
        default = 300;
        description = "Seconds of inactivity before the logind idle action runs.";
      };

      lidSwitch = mkOption {
        type = types.enum powerActions;
        default = "ignore";
        description = "Logind action for the lid switch.";
      };
    };

    millennium = {
      enable = mkEnableOption "Millennium and the Ojuny Big Picture theme";

      theme = mkOption {
        type = types.bool;
        default = true;
        description = "Install and enroll the generated Big Picture theme.";
      };

      name = mkOption {
        type = types.str;
        default = "ojuny-console";
        description = "Theme directory name and active theme key.";
      };

      accent = mkOption {
        type = types.nullOr types.str;
        default = null;
        description = "CSS color for the focus accent. Null uses base0D.";
      };
    };

  };
}
