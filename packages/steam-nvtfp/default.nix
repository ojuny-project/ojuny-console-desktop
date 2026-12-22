{
  lib,
  stdenv,
  fetchFromGitHub,
  libGL,
  libX11,
  libXdamage,
  libXext,
  libXfixes,
  libxcb,
  vulkan-headers,
  vulkan-loader,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "steam-nvtfp";
  version = "0.1.0";

  src = fetchFromGitHub {
    owner = "alessandrorebosio";
    repo = "steam-nvtfp";
    rev = "v${finalAttrs.version}";
    hash = "sha256-pUEQYpMp3Xu45XR8D5uruP1PAVkGpwZORau9pZrPX3I=";
  };

  buildInputs = [
    libGL
    libX11
    libXdamage
    libXext
    libXfixes
    libxcb
    vulkan-headers
    vulkan-loader
  ];

  installPhase = ''
    runHook preInstall
    install -Dm755 build/steamwebhelper-nv-tfp-vk.so "$out/lib/steam-nvtfp/steamwebhelper-nv-tfp-vk.so"
    install -Dm755 build/nvtfp-helper "$out/lib/steam-nvtfp/nvtfp-helper"
    runHook postInstall
  '';

  meta = {
    description = "GPU-only GLX_EXT_texture_from_pixmap emulation for Steam on NVIDIA and Xwayland";
    homepage = "https://github.com/alessandrorebosio/steam-nvtfp";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
  };
})
