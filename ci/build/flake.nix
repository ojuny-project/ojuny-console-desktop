{
  description = "ojuny-console-desktop build CI target";

  inputs.target.url = "path:../..";
  inputs.nixpkgs.follows = "target/nixpkgs";

  outputs =
    { self, target, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      mkFull =
        system:
        let
          pkgs = import nixpkgs { inherit system; };
          lib = pkgs.lib;
          packages = lib.filterAttrs (
            name: package:
            lib.isDerivation package
            && (system == "x86_64-linux" || name != "test-vm-session")
          ) (target.packages.${system} or { });
          configurations = lib.filterAttrs (
            _: configuration: (configuration.pkgs.stdenv.hostPlatform.system or null) == system
          ) (target.nixosConfigurations or { });
          entries =
            lib.mapAttrsToList (name: package: {
              name = "package-${name}";
              path = package;
            }) packages
            ++ lib.mapAttrsToList (name: configuration: {
              name = "system-${name}";
              path = configuration.config.system.build.toplevel;
            }) configurations;
        in
        pkgs.linkFarm "ojuny-console-desktop-build-full-${system}" entries;
    in
    {
      hydraJobs = builtins.listToAttrs (
        map (system: {
          name = system;
          value = { full = mkFull system; };
        }) systems
      );
    };
}
