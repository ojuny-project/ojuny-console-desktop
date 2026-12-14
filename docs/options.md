# Options

All options live under `desktop.ojuny.console.*` and are shared by the NixOS
and Home Manager modules. Defaults are listed with the option.

## Session

| Option | Type | Default | Meaning |
| --- | --- | --- | --- |
| `enable` | bool | `false` | Install the console session layer. |
| `session.name` | string | `"ojuny-console"` | Wayland session id and desktop file name. |
| `session.steamArgs` | list of string | `[ "-steamos" "-pipewire-dmabuf" "-gamepadui" ]` | Arguments passed to Steam. |
| `session.extraGamescopeArgs` | list of string | `[ ]` | Extra gamescope arguments. |
| `session.recoveryCommand` | string | `""` | Command run when the gaming session exits non-zero. |
| `autoLogin.enable` | bool | `false` | Enable display manager auto-login. NixOS only. |
| `autoLogin.user` | null or string | `null` | Account used for auto-login. |

`desktop.ojuny.console` always uses `ojuny-console.desktop`. It never writes,
replaces or claims `steam.desktop`. `programs.steam.gamescopeSession` is refused
by an assertion for the same reason.

The NixOS module enables the dux greeter with sway when the console layer is
enabled. With auto-login off the greeter lists the console session.

## Steam

| Option | Type | Default | Meaning |
| --- | --- | --- | --- |
| `steam.package` | null or package | `null` | Steam package. Null selects `millennium-steam` when Millennium is enabled, otherwise `pkgs.steam`. |
| `steam.extraArgs` | list of string | `[ ]` | Extra Steam arguments appended to `session.steamArgs`. |
| `steam.extraCompatPackages` | list of package | `[ ]` | Additional compatibility tools. |
| `steam.remotePlay` | bool | `false` | Open the Steam Remote Play firewall ports. |

## Display

| Option | Type | Default | Meaning |
| --- | --- | --- | --- |
| `display.hdr` | bool | `false` | Add `--hdr-enabled` to gamescope. |
| `display.vrr` | bool | `false` | Add `--adaptive-sync` to gamescope. |
| `display.width` | null or int | `null` | Add `-W`. Null uses the display mode. |
| `display.height` | null or int | `null` | Add `-H`. |
| `display.refresh` | null or int | `null` | Add `-r`. |

HDR and VRR depend on the GPU, kernel, Mesa and the display. The options only
pass the gamescope flags.

## Audio

| Option | Type | Default | Meaning |
| --- | --- | --- | --- |
| `audio.sink` | null or string | `null` | Exported as `PULSE_SINK`. |
| `audio.channelLayout` | null or string | `null` | Exported as `PULSE_CHANNEL_MAP`. |

## Input

| Option | Type | Default | Meaning |
| --- | --- | --- | --- |
| `input.steamHardware` | bool | `true` | Enable `hardware.steam-hardware`. |
| `input.extraUdevRules` | lines | `""` | Additional udev rules. |

## Power

| Option | Type | Default | Meaning |
| --- | --- | --- | --- |
| `power.idleAction` | null or enum | `"ignore"` | Logind idle action. |
| `power.idleDelay` | int | `300` | Seconds before the idle action runs. |
| `power.lidSwitch` | enum | `"ignore"` | Logind lid switch action. |

Power options are NixOS only. Home Manager ignores them.

## Millennium

| Option | Type | Default | Meaning |
| --- | --- | --- | --- |
| `millennium.enable` | bool | `false` | Apply the Millennium overlay and use `millennium-steam`. |
| `millennium.theme` | bool | `true` | Install and enroll the generated Big Picture theme. |
| `millennium.name` | string | `"ojuny-console"` | Theme directory name and `themes.activeTheme` value. |
| `millennium.accent` | null or string | `null` | CSS accent. Null uses base0D. |

The theme is generated from the Stylix palette when Stylix is imported, and from
the built-in Tokyo Night palette otherwise.

These options are NixOS-only and are ignored by the Home Manager module:
`autoLogin.*`, `power.*`, `steam.extraCompatPackages`, `input.steamHardware` and
`input.extraUdevRules`.
