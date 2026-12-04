# INVENTORY: flake.9.2
{
  pkgs,
  module,
}:
pkgs.testers.nixosTest {
  name = "ojuny-console-options";
  nodes.machine = {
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
    environment.systemPackages = [ pkgs.nixos-option ];
  };
  testScript = ''
    start_all()
    machine.wait_for_unit("multi-user.target")
    machine.succeed("nixos-option desktop.ojuny.console.enable | grep -qx true")
    machine.succeed("nixos-option desktop.ojuny.console.autoLogin.enable | grep -qx true")
    machine.succeed("nixos-option desktop.ojuny.console.autoLogin.user | grep -qx '\"player\"'")
    machine.succeed("nixos-option services.displayManager.autoLogin.enable | grep -qx true")
    machine.succeed("nixos-option services.displayManager.autoLogin.user | grep -qx '\"player\"'")
  '';
}
