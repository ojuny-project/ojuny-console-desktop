# Recovery

## Failure cases

| Failure | Result | Recovery |
| --- | --- | --- |
| gamescope fails to start | Session exits non-zero | `session.recoveryCommand` runs, then the display manager returns |
| Steam fails to start | gamescope exits non-zero | Same |
| Steam exits normally | Session ends with status 0 | Display manager returns |

## Recovery command

`session.recoveryCommand` is a shell command run by the session wrapper after a
non-zero exit. Leave it empty to let the display manager handle the return.

A useful command switches to the desktop target:

```nix
desktop.ojuny.console.session.recoveryCommand = "systemctl --user start graphical-session.target";
```

The exact command depends on how the desktop target is registered.

## Auto-login loop

With auto-login enabled and no recovery command, a failed session can return to
the greeter and log in again. Disable auto-login while debugging:

```nix
desktop.ojuny.console.autoLogin.enable = false;
```

## Manual checks

From a TTY or the desktop session:

```sh
systemctl --user status ojuny-console-shortcut
journalctl --user -u ojuny-console-shortcut -b
```

Steam's own log is under `~/.steam/steam/logs/`.
