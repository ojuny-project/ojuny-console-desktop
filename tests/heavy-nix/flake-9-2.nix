# INVENTORY: flake.9.2
{
  pkgs,
  module,
}:
let
  machine =
    { config, ... }:
    {
      imports = [ module ];
      system.stateVersion = "26.05";
      users.users.player = {
        isNormalUser = true;
      };
      desktop.ojuny.console = {
        enable = true;
        autoLogin = {
          enable = true;
          user = "player";
        };
      };
      environment.etc."ojuny-console-options.json".text = builtins.toJSON {
        consoleEnable = config.desktop.ojuny.console.enable;
        consoleAutoLoginEnable = config.desktop.ojuny.console.autoLogin.enable;
        consoleAutoLoginUser = config.desktop.ojuny.console.autoLogin.user;
        displayManagerAutoLoginEnable = config.services.displayManager.autoLogin.enable;
        displayManagerAutoLoginUser = config.services.displayManager.autoLogin.user;
      };
    };
in
pkgs.testers.nixosTest {
  name = "ojuny-console-options";
  nodes.machine = machine;
  testScript = ''
    start_all()
    machine.wait_for_unit("multi-user.target")
    machine.succeed("grep -qF '\"consoleEnable\":true' /etc/ojuny-console-options.json")
    machine.succeed("grep -qF '\"consoleAutoLoginEnable\":true' /etc/ojuny-console-options.json")
    machine.succeed("grep -qF '\"consoleAutoLoginUser\":\"player\"' /etc/ojuny-console-options.json")
    machine.succeed("grep -qF '\"displayManagerAutoLoginEnable\":true' /etc/ojuny-console-options.json")
    machine.succeed("grep -qF '\"displayManagerAutoLoginUser\":\"player\"' /etc/ojuny-console-options.json")
  '';
}
