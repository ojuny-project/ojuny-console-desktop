{ pkgs, settings }:
pkgs.runCommand "check-ojuny-console-settings-import" { } ''
  # INVENTORY: flake.8.1
  # INVENTORY: flake.8.6
  # INVENTORY: flake.8.7
  # INVENTORY: settings.1.6
  ${settings}/bin/ojuny-console-settings --help > /dev/null
  touch $out
''
