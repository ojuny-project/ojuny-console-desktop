{
  lib,
  writeShellApplication,
  coreutils,
  gamescope,
}:
{
  name ? "ojuny-console-session",
  steam ? null,
  steamArgs ? [
    "-steamos"
    "-pipewire-dmabuf"
    "-gamepadui"
  ],
  gamescopeArgs ? [
    "--steam"
    "-f"
  ],
  sessionEnv ? { },
  steamWebhelperShim ? null,
  recoveryCommand ? "",
}:
let
  steamBin = if steam == null then "steam" else "${steam}/bin/steam";
  gamescopeBin = if gamescope == null then "gamescope" else "${gamescope}/bin/gamescope";

  environmentExports = lib.optionalString (sessionEnv != { }) (
    lib.concatStringsSep "\n" (
      lib.mapAttrsToList (
        name: value: "export ${name}=${lib.escapeShellArg (toString value)}"
      ) sessionEnv
    )
  );

  effectiveSteamArgs =
    steamArgs
    ++ lib.optionals (steamWebhelperShim != null) [
      "-cef-force-gpu"
      "-cef-disable-xcomposite-workaround"
    ];

  steamCommand =
    if steamWebhelperShim == null then
      "${steamBin} ${lib.escapeShellArgs effectiveSteamArgs}"
    else
      "${coreutils}/bin/env LD_PRELOAD=${
        lib.escapeShellArg "${steamWebhelperShim}/lib/steam-nvtfp/steamwebhelper-nv-tfp-vk.so"
      } ${steamBin} ${lib.escapeShellArgs effectiveSteamArgs}";

  recovery = lib.optionalString (recoveryCommand != "") ''
    if [ "$status" -ne 0 ]; then
      ${recoveryCommand}
    fi
  '';
in
writeShellApplication {
  inherit name;

  runtimeInputs = lib.optional (gamescope != null) gamescope ++ lib.optional (steam != null) steam;

  text = ''
    set +e
    ${environmentExports}
    ${gamescopeBin} ${lib.escapeShellArgs gamescopeArgs} -- ${steamCommand}
    status=$?
    set -e

    ${recovery}

    exit "$status"
  '';
}
