{ lib, cfg }:
let
  inherit (cfg) display input session;

  touchModeNumber = {
    hover = 0;
    left = 1;
    right = 2;
    middle = 3;
    passthrough = 4;
  }.${input.touchMode};

  xkbEnvironment = lib.filterAttrs (_: value: value != "") {
    XKB_DEFAULT_LAYOUT = input.xkb.layout;
    XKB_DEFAULT_VARIANT = input.xkb.variant;
    XKB_DEFAULT_MODEL = input.xkb.model;
    XKB_DEFAULT_OPTIONS = input.xkb.options;
    XKB_DEFAULT_RULES = input.xkb.rules;
  };
in
{
  gamescopeArgs =
    [
      "--steam"
      "-f"
    ]
    ++ lib.optional display.hdr "--hdr-enabled"
    ++ lib.optional display.vrr "--adaptive-sync"
    ++ lib.optional display.hdrItmEnabled "--hdr-itm-enabled"
    ++ lib.optionals (display.sdrGamutWideness != 1.0) [
      "--sdr-gamut-wideness"
      (toString display.sdrGamutWideness)
    ]
    ++ lib.optionals (display.hdrSdrContentNits != 400) [
      "--hdr-sdr-content-nits"
      (toString display.hdrSdrContentNits)
    ]
    ++ lib.optionals (display.hdrItmSdrNits != 100) [
      "--hdr-itm-sdr-nits"
      (toString display.hdrItmSdrNits)
    ]
    ++ lib.optionals (display.hdrItmTargetNits != 1000) [
      "--hdr-itm-target-nits"
      (toString display.hdrItmTargetNits)
    ]
    ++ lib.optionals (display.width > 0) [
      "-w"
      (toString display.width)
    ]
    ++ lib.optionals (display.height > 0) [
      "-h"
      (toString display.height)
    ]
    ++ lib.optionals (display.refresh > 0) [
      "-r"
      (toString display.refresh)
    ]
    ++ lib.optionals (display.scaler != "auto") [
      "-S"
      display.scaler
    ]
    ++ lib.optionals (display.filter != "linear") [
      "-F"
      display.filter
    ]
    ++ lib.optionals (display.sharpness != 2) [
      "--sharpness"
      (toString display.sharpness)
    ]
    ++ lib.optionals (display.framerateLimit > 0) [
      "--framerate-limit"
      (toString display.framerateLimit)
    ]
    ++ lib.optional display.forceWindowsFullscreen "--force-windows-fullscreen"
    ++ lib.optional display.immediateFlips "--immediate-flips"
    ++ lib.optional display.forceComposition "--force-composition"
    ++ lib.optionals (display.forceOrientation != "normal") [
      "--force-orientation"
      display.forceOrientation
    ]
    ++ lib.optionals (input.mouseSensitivity != 1.0) [
      "-s"
      (toString input.mouseSensitivity)
    ]
    ++ lib.optional input.forceGrabCursor "--force-grab-cursor"
    ++ [
      "--default-touch-mode"
      (toString touchModeNumber)
    ]
    ++ session.extraGamescopeArgs;

  environment = xkbEnvironment;
}
