# ojuny-console-desktop

The session layer for Ojuny Console. It provides a gamescope Steam Big Picture
session, a dux greeter, a Millennium theme for Big Picture and the Steam
shortcut writer used by the console template. It exports a NixOS module, a Home
Manager module and standalone packages.

Status: implemented, not hardware-tested. Flake evaluation passes. The VM test
is available as a package and is not part of `nix flake check`.

## What it installs

- `ojuny-console.desktop`, session id `ojuny-console`. The standard
  `steam.desktop` is never written, replaced or claimed.
- A gamescope wrapper running
  `steam -steamos -pipewire-dmabuf -gamepadui`.
- Millennium with a generated Big Picture theme, when enabled.
- The dux greeter with sway, when the console layer is enabled.
- `ojuny-console-shortcut`, the non-Steam shortcut reconciler used by the
  template for applications and web apps.

The console settings frontend was removed. nix-web-gui is the settings surface
used by the console template.

The session exposes typed gamescope display, rendering and input options under
`desktop.ojuny.console.display.*` and `desktop.ojuny.console.input.*`, including
HDR, VRR, resolution, refresh rate, touch mode, XKB layout and controller
compatibility. `session.extraGamescopeArgs` remains the raw fallback.

## Requirements

- NixOS or Home Manager with flakes enabled.
- Steam from nixpkgs, with unfree packages allowed.
- gamescope and a Wayland display manager.
- A Steam account. The repository does not store one.

## Install on NixOS

```nix
{
  inputs.ojuny-console-desktop.url = "github:ojuny-project/ojuny-console-desktop";

  outputs = { nixpkgs, ojuny-console-desktop, ... }: {
    nixosConfigurations.console = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        ojuny-console-desktop.nixosModules.default
        {
          nixpkgs.config.allowUnfree = true;

          desktop.ojuny.console = {
            enable = true;
            autoLogin.enable = true;
            autoLogin.user = "player";
          };
        }
      ];
    };
  };
}
```

Do not enable `programs.steam.gamescopeSession`. It writes `steam.desktop` and
claims the `steam` session id. The module refuses that configuration with an
assertion.

## Try it

Run the console session without installing the module:

```console
$ nix run github:ojuny-project/ojuny-console-desktop
```

The runner uses temporary `XDG_CONFIG_HOME`, `XDG_STATE_HOME`, `XDG_CACHE_HOME`
and `XDG_DATA_HOME` directories, and falls back to the bundled Mesa drivers when
`/run/opengl-driver` is absent.

## Install with Home Manager

```nix
{
  imports = [ ojuny-console-desktop.homeManagerModules.default ];

  desktop.ojuny.console = {
    enable = true;
  };
}
```

Home Manager copies the session file into
`~/.local/share/wayland-sessions`. GDM and LightDM do not scan the user profile,
so link it into `/usr/share/wayland-sessions` or configure the display manager.
`autoLogin`, `power` and the greeter are NixOS-only options.

## Tests

```sh
nix flake check
nix build .#test-vm-session
```

`nix flake check` covers evaluation, session desktop file, the theme and the
shortcut writer. `test-vm-session` builds a NixOS VM and checks that
`ojuny-console.desktop` exists and `steam.desktop` does not.

## Limits

- Big Picture theming depends on Millennium and on Steam's internal class names.
  A Steam update can break the theme or the injector. Pin the flake inputs and
  keep `millennium.enable = false` as a recovery switch.
- The shortcut reconciler writes Steam userdata, serializes writes with a file
  lock and skips the write while Steam is running.
- Text fields need a keyboard. Use Steam+X for the on-screen keyboard.
- HDR and VRR depend on the GPU, kernel, Mesa and the display.
- No game compatibility guarantee, no Steam account handling, no hardware
  certification.

## Documentation

- [docs/options.md](docs/options.md): every option and its default.
- [docs/sessions.md](docs/sessions.md): session id, launch path, greeter and
  auto-login.
- [docs/design.md](docs/design.md): repository and runtime design.
- [docs/recovery.md](docs/recovery.md): failure modes and recovery.
- [docs/steam-state.md](docs/steam-state.md): what Nix owns and what Steam owns.

## License

GPL-3.0.
