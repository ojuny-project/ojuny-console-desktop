{
  pkgs,
  steam,
  gamescope,
}:
let
  steamWebhelperShim =
    if pkgs.stdenv.hostPlatform.isLinux && pkgs.stdenv.hostPlatform.isx86_64 then
      pkgs.callPackage ../steam-nvtfp { }
    else
      null;

  session = (pkgs.callPackage ../console-session { inherit gamescope; }) {
    inherit steam steamWebhelperShim;
  };
in
pkgs.writeShellApplication {
  name = "ojuny-console";
  runtimeInputs = [
    pkgs.dbus
    pkgs.coreutils
  ];
  text = ''
    root="''${XDG_RUNTIME_DIR:-/tmp}/ojuny-console-$$"
    export XDG_CONFIG_HOME="$root/config"
    export XDG_STATE_HOME="$root/state"
    export XDG_CACHE_HOME="$root/cache"
    export XDG_DATA_HOME="$root/data"
    mkdir -p "$XDG_CONFIG_HOME" "$XDG_STATE_HOME" "$XDG_CACHE_HOME" "$XDG_DATA_HOME"

    if [ ! -e /run/opengl-driver ]; then
      export __EGL_VENDOR_LIBRARY_FILENAMES="${pkgs.mesa}/share/glvnd/egl_vendor.d/50_mesa.json''${__EGL_VENDOR_LIBRARY_FILENAMES:+:$__EGL_VENDOR_LIBRARY_FILENAMES}"
      export GBM_BACKENDS_PATH="${pkgs.mesa}/lib/gbm''${GBM_BACKENDS_PATH:+:$GBM_BACKENDS_PATH}"
      export LIBGL_DRIVERS_PATH="${pkgs.mesa}/lib/dri''${LIBGL_DRIVERS_PATH:+:$LIBGL_DRIVERS_PATH}"
      export LIBGL_ALWAYS_SOFTWARE="''${LIBGL_ALWAYS_SOFTWARE:-1}"
      export VK_DRIVER_FILES="${pkgs.mesa}/share/vulkan/icd.d/lvp_icd.${pkgs.stdenv.hostPlatform.uname.processor}.json''${VK_DRIVER_FILES:+:$VK_DRIVER_FILES}"
    fi

    export XDG_CURRENT_DESKTOP=gamescope
    export XDG_SESSION_DESKTOP=ojuny-console
    export XDG_SESSION_TYPE=wayland

    exec dbus-run-session --config-file=${pkgs.dbus}/share/dbus-1/session.conf -- ${session}/bin/ojuny-console-session "$@"
  '';
}
