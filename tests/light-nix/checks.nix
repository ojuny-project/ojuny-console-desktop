{
  self,
  pkgs,
  lib,
}:
let
  system = "x86_64-linux";
  nixosLib = self.inputs.nixpkgs.lib;
  colorLib = import ../../lib/theme-colors.nix { inherit lib; };
  defaults = import ../../lib/defaults.nix;
  flakeLock = builtins.fromJSON (builtins.readFile ../../flake.lock);

  unfree = {
    nixpkgs.config.allowUnfree = true;
  };
  console = attrs: { desktop.ojuny.console = attrs; };

  nixosSystem =
    extra:
    nixosLib.nixosSystem {
      inherit system;
      modules = [
        self.nixosModules.default
        {
          system.stateVersion = "26.05";
          fileSystems."/" = {
            device = "/dev/vda1";
            fsType = "ext4";
          };
          boot.loader.grub.devices = [ "/dev/vda" ];
        }
      ]
      ++ extra;
    };
  nixos = extra: (nixosSystem extra).config;

  referenceSteam = nixos [
    unfree
    ({ pkgs, ... }: {
      desktop.ojuny.console = {
        enable = true;
        millennium.enable = false;
        steam.package = pkgs.steam;
      };
    })
  ];
  referenceMillennium = nixos [
    unfree
    ({ pkgs, ... }: {
      desktop.ojuny.console = {
        enable = true;
        millennium.enable = false;
        steam.package = pkgs.millennium-steam;
      };
      nixpkgs.overlays = [ self.inputs.millennium.overlays.default ];
    })
  ];
  millenniumPackage = (hmPkgs.extend self.inputs.millennium.overlays.default).millennium-steam;

  hmPkgs = import self.inputs.nixpkgs {
    inherit system;
    config.allowUnfree = true;
  };
  hmWith =
    base: extra:
    (self.inputs.home-manager.lib.homeManagerConfiguration {
      pkgs = hmPkgs;
      modules =
        base
        ++ [
          {
            home.username = "player";
            home.homeDirectory = "/tmp/home-player";
            home.stateVersion = "24.05";
          }
        ]
        ++ extra;
    }).config;
  hm = hmWith [ self.homeManagerModules.default ];

  opts =
    extra:
    (nixosLib.evalModules {
      modules = [ (import ../../lib/ojuny-options.nix) ] ++ extra;
      specialArgs = { inherit pkgs; };
    }).config;

  evalOk = thunk: (builtins.tryEval (builtins.deepSeq thunk true)).success;
  holds = cfg: lib.all (assertion: assertion.assertion) cfg.assertions;
  configOk =
    thunk:
    let
      result = builtins.tryEval (
        let
          cfg = thunk;
        in
        {
          inherit cfg;
          ok = holds cfg;
        }
      );
    in
    result.success && result.value.ok;
  rejects = thunk: !(evalOk thunk);
  rejectsConfig = thunk: !(configOk thunk);
  hasMessage =
    cfg: needle:
    lib.any (assertion: lib.hasInfix needle assertion.message && !assertion.assertion) cfg.assertions;

  check =
    id: ok:
    pkgs.runCommand "check-${id}"
      {
        passthru = {
          checkOk = ok;
        };
      }
      (
        if ok then
          "touch $out"
        else
          ''
            echo "check ${id} failed" >&2
            exit 1
          ''
      );
  runCheck = id: script: pkgs.runCommand "check-${id}" { } script;

  packageName = package: package.pname or package.name or "";
  packageNames = packages: map packageName packages;
  hasPackage = name: packages: lib.any (package: packageName package == name) packages;
  countPackage =
    name: packages: builtins.length (builtins.filter (package: packageName package == name) packages);

  sessionPkg = self.packages.${system}.ojuny-console-session;
  settingsPkg = self.packages.${system}.ojuny-console-settings;
  shortcutPkg = self.packages.${system}.ojuny-console-shortcut;
  themePkg = self.packages.${system}.ojuny-console-theme;

  isNixModule = file: file.hasExt "nix" && file.name != "flake.nix" && !(lib.hasPrefix "_" file.name);
  importTree = path: lib.fileset.toList (lib.fileset.fileFilter isNixModule path);

  powerActions = [
    "ignore"
    "poweroff"
    "reboot"
    "halt"
    "suspend"
    "hibernate"
    "hybrid-sleep"
    "suspend-then-hibernate"
    "lock"
    "kexec"
  ];

  expectedTheme = (
    (pkgs.callPackage ../../packages/millennium-theme { }) {
      name = "ojuny-console";
      colors = colorLib.palette;
      accent = null;
    }
  );
  expectedSettings = pkgs.callPackage ../../packages/console-settings {
    nix-settings-gui = self.inputs.nix-settings-gui.packages.${system}.nix-settings-gui;
  };

  fakeSteam =
    let
      base = pkgs.runCommand "hello" { } ''
        mkdir -p $out/bin
        touch $out/bin/steam
      '';
    in
    base
    // {
      pname = "hello";
      version = "0";
      override = _: fakeSteam;
    };

  hmFile = h: name: h.home.file.${name}.source;
  desktopFile = name: ".local/share/wayland-sessions/${name}.desktop";

  allChecks = {
    # INVENTORY: flake.1.1
    "flake.1.1" =
      (nixosSystem [ ]).options.desktop.ojuny.console.enable.isDefined
      && (nixos [ ]).desktop.ojuny.console.enable == false;

    # INVENTORY: flake.1.2
    "flake.1.2" =
      (nixosSystem [ ]).options.desktop.ojuny.console.enable.isDefined
      && (nixos [ ]).desktop.ojuny.console.enable == false;

    # INVENTORY: flake.1.3
    "flake.1.3" =
      let
        names = builtins.attrNames self.modules.nixos;
        pieces = [
          ../../modules/nixos/options.nix
          ../../modules/nixos/session.nix
          ../../modules/nixos/steam.nix
          ../../modules/nixos/display.nix
          ../../modules/nixos/audio.nix
          ../../modules/nixos/input.nix
          ../../modules/nixos/power.nix
          ../../modules/nixos/millennium.nix
          ../../modules/nixos/settings.nix
        ];
      in
      lib.elem "ojuny-console" names
      && lib.elem "ojuny-console-options" names
      && lib.all builtins.pathExists pieces;

    # INVENTORY: flake.2.1
    "flake.2.1" = builtins.isFunction self.homeManagerModules.default;

    # INVENTORY: flake.2.2
    "flake.2.2" =
      let
        h = hm [ ];
      in
      h.desktop.ojuny.console.session.name == "ojuny-console"
      && h.desktop.ojuny.console.millennium.theme == true;

    # INVENTORY: flake.2.3
    "flake.2.3" =
      let
        h = hm [ (console { enable = false; }) ];
        baseline = hmWith [ ] [ ];
      in
      builtins.length h.home.packages == builtins.length baseline.home.packages
      && builtins.attrNames h.home.file == builtins.attrNames baseline.home.file
      && builtins.attrNames h.systemd.user.services == builtins.attrNames baseline.systemd.user.services;

    # INVENTORY: flake.2.4
    "flake.2.4" =
      let
        h = hm [
          (console {
            enable = true;
            settings.enable = true;
            settings.root = "/tmp/root";
          })
        ];
      in
      h.home.username == "player" && holds h;

    # INVENTORY: flake.3.1
    "flake.3.1" =
      let
        moduleFor = module: hmWith [ module ] [ (console { enable = true; }) ];
        snapshot =
          h:
          {
            session = h.desktop.ojuny.console.session.name;
            packages = map (p: p.name) h.home.packages;
            files = builtins.attrNames h.home.file;
            services = builtins.attrNames h.systemd.user.services;
          };
      in
      builtins.toJSON (snapshot (moduleFor self.homeManagerModules.default))
      == builtins.toJSON (snapshot (moduleFor self.homeModules.default));

    # INVENTORY: flake.3.2
    "flake.3.2" =
      let
        moduleFor =
          module:
          hmWith
            [ module ]
            [
              (console { enable = true; })
            ];
        primary = moduleFor self.homeManagerModules.default;
        alias = moduleFor self.homeModules.default;
        snapshot = h: {
          packages = map (p: p.outPath or (packageName p)) h.home.packages;
          files = builtins.mapAttrs (_: value: value.source) h.home.file;
        };
      in
      builtins.toJSON (snapshot primary) == builtins.toJSON (snapshot alias);

    # INVENTORY: flake.4.1
    "flake.4.1" =
      builtins.isFunction self.lib.annotationCheck
      &&
        (self.lib.annotationCheck {
          pkgs = pkgs;
          files = [ ];
        }).drvPath != "";

    # INVENTORY: flake.4.4
    "flake.4.4" =
      let
        mk = import ../../lib/mk-annotation-check.nix { lib = nixosLib; };
      in
      builtins.isFunction mk
      &&
        (mk {
          pkgs = pkgs;
          files = [ ];
        }).drvPath != "";

    # INVENTORY: flake.5.1
    "flake.5.1" = runCheck "flake.5.1" ''
      test -x ${sessionPkg}/bin/ojuny-console-session
      touch $out
    '';

    # INVENTORY: flake.5.4
    "flake.5.4" =
      let
        p = import self.inputs.nixpkgs {
          inherit system;
          config.allowUnfree = false;
        };
      in
      ((p.callPackage ../../packages/console-session { }) { }).drvPath != "";

    # INVENTORY: flake.7.1
    "flake.7.1" = runCheck "flake.7.1" ''
      test -x ${shortcutPkg}/bin/ojuny-console-shortcut
      touch $out
    '';

    # INVENTORY: flake.9.1
    "flake.9.1" = self.packages.${system}.test-vm-session.name == "ojuny-console-session";

    # INVENTORY: flake.9.5
    "flake.9.5" =
      self.packages.${system} ? test-vm-session && !(self.checks.${system} ? test-vm-session);

    # INVENTORY: flake.9.6
    "flake.9.6" =
      let
        p = import self.inputs.nixpkgs {
          inherit system;
          config.allowUnfree = false;
        };
        test = import ../../tests/vm-session.nix {
          pkgs = p;
          module = self.nixosModules.default;
        };
      in
      lib.hasInfix "config.allowUnfree = true" (builtins.readFile ../../tests/vm-session.nix)
      && test.drvPath != "";

    # INVENTORY: flake.10.1
    "flake.10.1" =
      self.packages.${system}.default.drvPath == self.packages.${system}.ojuny-console-session.drvPath;

    # INVENTORY: flake.10.2
    "flake.10.2" = lib.hasPrefix "ojuny-console-session" self.packages.${system}.default.name;

    # INVENTORY: flake.10.3
    "flake.10.3" =
      let
        names = builtins.attrNames self.apps.${system};
      in
      lib.elem "run" names && !(lib.elem "default" names);

    # INVENTORY: flake.11.1
    "flake.11.1" = lib.hasSuffix "/bin/ojuny-console-settings-run" self.apps.${system}.run.program;

    # INVENTORY: flake.11.4
    "flake.11.4" = lib.hasInfix "current directory" self.apps.${system}.run.meta.description;

    # INVENTORY: flake.12.3
    "flake.12.3" = !(self.checks.${system} ? test-vm-session);

    # INVENTORY: flake.14.1
    "flake.14.1" =
      lib.hasInfix "systems = nixpkgs.lib.systems.flakeExposed;" (builtins.readFile ../../flake.nix)
      && nixosLib.systems.flakeExposed == self.inputs.nixpkgs.lib.systems.flakeExposed;

    # INVENTORY: flake.14.2
    "flake.14.2" = lib.all (
      s:
      let
        result = builtins.tryEval (builtins.attrNames self.packages.${s} != [ ]);
      in
      result.success && result.value
    ) nixosLib.systems.flakeExposed;

    # INVENTORY: flake.14.3
    "flake.14.3" =
      let
        names = builtins.attrNames self.packages.${system};
      in
      lib.all (name: lib.elem name names) [
        "ojuny-console-session"
        "ojuny-console-settings"
        "ojuny-console-theme"
        "ojuny-console-shortcut"
        "test-vm-session"
      ];

    # INVENTORY: flake.14.4
    "flake.14.4" = !(self.packages ? mips64el-linux);

    # INVENTORY: flake.15.1
    "flake.15.1" =
      let
        files = importTree ../../modules;
        allFiles = lib.fileset.toList ../../modules;
        expected = builtins.filter (
          path:
          lib.hasSuffix ".nix" (toString path)
          && builtins.baseNameOf (toString path) != "flake.nix"
          && !(lib.hasPrefix "_" (builtins.baseNameOf (toString path)))
        ) allFiles;
        sort = list: lib.sort (a: b: toString a < toString b) list;
      in
      sort files == sort expected;

    # INVENTORY: flake.15.2
    "flake.15.2" =
      let
        files = map toString (importTree ../../modules);
      in
      lib.any (path: lib.hasSuffix "modules/nixos/default.nix" path) files
      && lib.any (path: lib.hasSuffix "modules/home-manager/default.nix" path) files
      && lib.any (path: lib.hasSuffix "modules/flake/packages.nix" path) files;

    # INVENTORY: flake.15.3
    "flake.15.3" =
      !(isNixModule {
        hasExt = ext: ext == "nix";
        name = "flake.nix";
      });

    # INVENTORY: flake.15.4
    "flake.15.4" =
      !(isNixModule {
        hasExt = ext: ext == "nix";
        name = "_ignored.nix";
      });

    # INVENTORY: flake.15.5
    "flake.15.5" =
      !(isNixModule {
        hasExt = ext: ext == "md";
        name = "README.md";
      });

    # INVENTORY: flake.15.6
    "flake.15.6" =
      let
        isModule =
          value:
          builtins.isAttrs value || builtins.isFunction value || builtins.isPath value;
      in
      isModule self.inputs.flake-parts.flakeModules.modules
      && isModule self.inputs.home-manager.flakeModules.home-manager;

    # INVENTORY: flake.16.1
    "flake.16.1" = flakeLock.nodes.nixpkgs.original.ref == "nixos-unstable";

    # INVENTORY: flake.16.2
    "flake.16.2" =
      flakeLock.nodes.home-manager.inputs.nixpkgs == [ "nixpkgs" ]
      && flakeLock.nodes.nix-settings-gui.inputs.nixpkgs == [ "nixpkgs" ]
      && flakeLock.nodes.millennium.inputs.nixpkgs == [ "nixpkgs" ];

    # INVENTORY: flake.16.3
    "flake.16.3" = flakeLock.nodes.flake-parts.inputs.nixpkgs-lib == [ "nixpkgs" ];

    # INVENTORY: flake.16.4
    "flake.16.4" = lib.all (
      node:
      let
        locked = node.locked or null;
      in
      locked == null || ((locked.rev or "") != "" && (locked.type or "") != "path")
    ) (lib.attrValues flakeLock.nodes);

    # INVENTORY: flake.16.5
    "flake.16.5" = flakeLock.nodes.millennium.original.dir == "packages/nix";

    # INVENTORY: options.1.1
    "options.1.1" = (opts [ ]).desktop.ojuny.console.enable == false;

    # INVENTORY: options.1.2
    "options.1.2" =
      (opts [ (console { enable = true; }) ]).desktop.ojuny.console.enable == true
      && (opts [ (console { enable = false; }) ]).desktop.ojuny.console.enable == false;

    # INVENTORY: options.1.3
    "options.1.3" = rejects ((opts [ (console { enable = "yes"; }) ]).desktop.ojuny.console.enable);

    # INVENTORY: options.2.1
    "options.2.1" = (opts [ ]).desktop.ojuny.console.desktopSession == "ojuny";

    # INVENTORY: options.2.2
    "options.2.2" =
      (opts [ (console { desktopSession = "plasma"; }) ]).desktop.ojuny.console.desktopSession
      == "plasma";

    # INVENTORY: options.2.3
    "options.2.3" =
      let
        n = nixos [
          unfree
          (console {
            enable = true;
            desktopSession = "plasma";
          })
        ];
        h = hm [
          (console {
            enable = true;
            desktopSession = "plasma";
          })
        ];
        hits = builtins.filter (path: builtins.match ".*plasma\\.desktop" path != null) (
          map toString n.services.displayManager.sessionPackages ++ builtins.attrNames h.home.file
        );
      in
      hits == [ ];

    # INVENTORY: options.3.1
    "options.3.1" = (opts [ ]).desktop.ojuny.console.autoLogin.enable == false;

    # INVENTORY: options.3.2
    "options.3.2" =
      (opts [ (console { autoLogin.enable = true; }) ]).desktop.ojuny.console.autoLogin.enable == true;

    # INVENTORY: options.3.3
    "options.3.3" =
      let
        h = hm [
          (console {
            enable = true;
            autoLogin.enable = true;
          })
        ];
      in
      (h.services.displayManager or null) == null && (h.services.getty or null) == null;

    # INVENTORY: options.4.1
    "options.4.1" = (opts [ ]).desktop.ojuny.console.autoLogin.user == null;

    # INVENTORY: options.4.2
    "options.4.2" =
      (opts [ (console { autoLogin.user = "player"; }) ]).desktop.ojuny.console.autoLogin.user
      == "player";

    # INVENTORY: options.4.3
    "options.4.3" =
      (nixos [
        unfree
        (console { enable = true; })
      ]).services.displayManager.autoLogin.enable != true;

    # INVENTORY: options.5.1
    "options.5.1" = (opts [ ]).desktop.ojuny.console.steam.package == null;

    # INVENTORY: options.5.2
    "options.5.2" = lib.hasPrefix "/nix/store/" (
      (opts [ (console { steam.package = pkgs.hello; }) ]).desktop.ojuny.console.steam.package.outPath
    );

    # INVENTORY: options.5.3
    "options.5.3" =
      let
        on = nixos [
          unfree
          (console {
            enable = true;
            millennium.enable = true;
            steam.package = null;
          })
        ];
        off = nixos [
          unfree
          (console {
            enable = true;
            millennium.enable = false;
            steam.package = null;
          })
        ];
      in
      on.programs.steam.package.drvPath == referenceMillennium.programs.steam.package.drvPath
      && off.programs.steam.package.drvPath == referenceSteam.programs.steam.package.drvPath;

    # INVENTORY: options.6.1
    "options.6.1" = (opts [ ]).desktop.ojuny.console.steam.extraArgs == [ ];

    # INVENTORY: options.6.2
    "options.6.2" =
      (opts [
        (console {
          steam.extraArgs = [
            "-a"
            "-b"
          ];
        })
      ]).desktop.ojuny.console.steam.extraArgs == [
        "-a"
        "-b"
      ];

    # INVENTORY: options.7.1
    "options.7.1" = (opts [ ]).desktop.ojuny.console.steam.extraCompatPackages == [ ];

    # INVENTORY: options.7.2
    "options.7.2" =
      builtins.length
        (opts [ (console { steam.extraCompatPackages = [ pkgs.hello ]; }) ])
        .desktop.ojuny.console.steam.extraCompatPackages == 1;

    # INVENTORY: options.7.3
    "options.7.3" =
      let
        cfg = nixos [
          unfree
          ({ pkgs, ... }: {
            desktop.ojuny.console = {
              enable = true;
              steam.extraCompatPackages = [ pkgs.hello ];
            };
          })
        ];
      in
      map (package: package.pname) cfg.programs.steam.extraCompatPackages == [ "hello" ];

    # INVENTORY: options.8.1
    "options.8.1" = (opts [ ]).desktop.ojuny.console.steam.remotePlay == false;

    # INVENTORY: options.9.1
    "options.9.1" = (opts [ ]).desktop.ojuny.console.session.name == "ojuny-console";

    # INVENTORY: options.9.2
    "options.9.2" =
      (opts [ (console { session.name = "console"; }) ]).desktop.ojuny.console.session.name == "console";

    # INVENTORY: options.10.1
    "options.10.1" =
      (opts [ ]).desktop.ojuny.console.session.steamArgs == [
        "-steamos"
        "-pipewire-dmabuf"
        "-gamepadui"
      ];

    # INVENTORY: options.10.2
    "options.10.2" =
      (opts [ (console { session.steamArgs = [ "-bigpicture" ]; }) ])
      .desktop.ojuny.console.session.steamArgs == [ "-bigpicture" ];

    # INVENTORY: options.10.3
    "options.10.3" = (opts [ ]).desktop.ojuny.console.session.steamArgs == defaults.steamArgs;

    # INVENTORY: options.11.1
    "options.11.1" = (opts [ ]).desktop.ojuny.console.session.extraGamescopeArgs == [ ];

    # INVENTORY: options.12.1
    "options.12.1" = (opts [ ]).desktop.ojuny.console.session.recoveryCommand == "";

    # INVENTORY: options.12.2
    "options.12.2" =
      (opts [ (console { session.recoveryCommand = "systemctl reboot"; }) ])
      .desktop.ojuny.console.session.recoveryCommand == "systemctl reboot";

    # INVENTORY: options.13.1
    "options.13.1" = (opts [ ]).desktop.ojuny.console.display.hdr == false;

    # INVENTORY: options.14.1
    "options.14.1" = (opts [ ]).desktop.ojuny.console.display.vrr == false;

    # INVENTORY: options.15.1
    "options.15.1" = (opts [ ]).desktop.ojuny.console.display.width == null;

    # INVENTORY: options.15.2
    "options.15.2" =
      (opts [ (console { display.width = 1920; }) ]).desktop.ojuny.console.display.width == 1920;

    # INVENTORY: options.16.1
    "options.16.1" = (opts [ ]).desktop.ojuny.console.display.height == null;

    # INVENTORY: options.16.2
    "options.16.2" =
      (opts [ (console { display.height = 1080; }) ]).desktop.ojuny.console.display.height == 1080;

    # INVENTORY: options.17.1
    "options.17.1" = (opts [ ]).desktop.ojuny.console.display.refresh == null;

    # INVENTORY: options.17.2
    "options.17.2" =
      (opts [ (console { display.refresh = 120; }) ]).desktop.ojuny.console.display.refresh == 120;

    # INVENTORY: options.18.1
    "options.18.1" = (opts [ ]).desktop.ojuny.console.audio.sink == null;

    # INVENTORY: options.18.2
    "options.18.2" =
      (opts [ (console { audio.sink = "alsa_output.hdmi"; }) ]).desktop.ojuny.console.audio.sink
      == "alsa_output.hdmi";

    # INVENTORY: options.19.1
    "options.19.1" = (opts [ ]).desktop.ojuny.console.audio.channelLayout == null;

    # INVENTORY: options.19.2
    "options.19.2" =
      (opts [ (console { audio.channelLayout = "front-left,front-right"; }) ])
      .desktop.ojuny.console.audio.channelLayout == "front-left,front-right";

    # INVENTORY: options.20.1
    "options.20.1" = (opts [ ]).desktop.ojuny.console.input.steamHardware == true;

    # INVENTORY: options.20.2
    "options.20.2" =
      (opts [ (console { input.steamHardware = false; }) ]).desktop.ojuny.console.input.steamHardware
      == false;

    # INVENTORY: options.20.3
    "options.20.3" =
      let
        h = hm [
          (console {
            enable = true;
            input.steamHardware = false;
          })
        ];
      in
      (h.hardware.steam-hardware or null) == null && (h.services.udev or null) == null;

    # INVENTORY: options.21.1
    "options.21.1" = (opts [ ]).desktop.ojuny.console.input.extraUdevRules == "";

    # INVENTORY: options.21.2
    "options.21.2" =
      let
        rules = "SUBSYSTEM==\"input\", MODE=\"0660\"\nSUBSYSTEM==\"usb\", MODE=\"0660\"";
      in
      (opts [ (console { input.extraUdevRules = rules; }) ]).desktop.ojuny.console.input.extraUdevRules
      == rules;

    # INVENTORY: options.21.3
    "options.21.3" =
      let
        h = hm [
          (console {
            enable = true;
            input.extraUdevRules = "SUBSYSTEM==\"input\", MODE=\"0660\"";
          })
        ];
      in
      (h.services.udev or null) == null;

    # INVENTORY: options.22.1
    "options.22.1" = (opts [ ]).desktop.ojuny.console.power.idleAction == "ignore";

    # INVENTORY: options.22.3
    "options.22.3" = lib.all (
      action:
      (opts [ (console { power.idleAction = action; }) ]).desktop.ojuny.console.power.idleAction == action
    ) powerActions;

    # INVENTORY: options.22.4
    "options.22.4" = rejects (
      (opts [ (console { power.idleAction = "sleep"; }) ]).desktop.ojuny.console.power.idleAction
    );

    # INVENTORY: options.23.1
    "options.23.1" = (opts [ ]).desktop.ojuny.console.power.idleDelay == 300;

    # INVENTORY: options.23.2
    "options.23.2" =
      (opts [ (console { power.idleDelay = 60; }) ]).desktop.ojuny.console.power.idleDelay == 60;

    # INVENTORY: options.24.1
    "options.24.1" = (opts [ ]).desktop.ojuny.console.power.lidSwitch == "ignore";

    # INVENTORY: options.24.2
    "options.24.2" =
      (opts [ (console { power.lidSwitch = "suspend"; }) ]).desktop.ojuny.console.power.lidSwitch
      == "suspend";

    # INVENTORY: options.24.3
    "options.24.3" = rejects (
      (opts [ (console { power.lidSwitch = null; }) ]).desktop.ojuny.console.power.lidSwitch
    );

    # INVENTORY: options.25.1
    "options.25.1" = (opts [ ]).desktop.ojuny.console.millennium.enable == false;

    # INVENTORY: options.25.2
    "options.25.2" =
      let
        on = nixos [
          unfree
          (console {
            enable = true;
            millennium.enable = true;
          })
        ];
        off = nixos [
          unfree
          (console {
            enable = true;
            millennium.enable = false;
          })
        ];
      in
      builtins.length on.nixpkgs.overlays > builtins.length off.nixpkgs.overlays
      && on.systemd.user.services ? ojuny-console-theme
      && !(off.systemd.user.services ? ojuny-console-theme)
      && on.programs.steam.package.drvPath == referenceMillennium.programs.steam.package.drvPath
      && off.programs.steam.package.drvPath == referenceSteam.programs.steam.package.drvPath;

    # INVENTORY: options.26.1
    "options.26.1" = (opts [ ]).desktop.ojuny.console.millennium.theme == true;

    # INVENTORY: options.26.2
    "options.26.2" =
      let
        cfg = nixos [
          unfree
          (console {
            enable = true;
            millennium.enable = true;
            millennium.theme = false;
          })
        ];
      in
      !(cfg.systemd.user.services ? ojuny-console-theme);

    # INVENTORY: options.27.1
    "options.27.1" = (opts [ ]).desktop.ojuny.console.millennium.name == "ojuny-console";

    # INVENTORY: options.28.1
    "options.28.1" = (opts [ ]).desktop.ojuny.console.millennium.accent == null;

    # INVENTORY: options.29.1
    "options.29.1" = (opts [ ]).desktop.ojuny.console.settings.enable == false;

    # INVENTORY: options.29.2
    "options.29.2" =
      let
        n = nixos [
          unfree
          (console {
            enable = true;
            settings.enable = true;
            settings.root = "/tmp/root";
          })
        ];
        h = hm [
          (console {
            enable = true;
            settings.enable = true;
            settings.root = "/tmp/root";
          })
        ];
      in
      hasPackage "ojuny-console-settings" n.environment.systemPackages
      && hasPackage "ojuny-console-settings" h.home.packages;

    # INVENTORY: options.30.1
    "options.30.1" = (opts [ ]).desktop.ojuny.console.settings.root == null;

    # INVENTORY: options.30.2
    "options.30.2" =
      (opts [ (console { settings.root = "/etc/nixos"; }) ]).desktop.ojuny.console.settings.root
      == "/etc/nixos";

    # INVENTORY: options.30.3
    "options.30.3" =
      let
        n = nixos [
          unfree
          (console {
            enable = true;
            settings.enable = true;
            settings.root = null;
          })
        ];
        h = hm [
          (console {
            enable = true;
            settings.enable = true;
            settings.root = null;
          })
        ];
      in
      countPackage "ojuny-console-settings" n.environment.systemPackages == 1
      && countPackage "ojuny-console-settings" h.home.packages == 1
      && !(n.systemd.user.services ? ojuny-console-shortcut)
      && !(h.systemd.user.services ? ojuny-console-shortcut);

    # INVENTORY: options.31.1
    "options.31.1" = (opts [ ]).desktop.ojuny.console.settings.applyCommand == null;

    # INVENTORY: options.32.1
    "options.32.1" = (opts [ ]).desktop.ojuny.console.settings.package == null;

    # INVENTORY: options.32.2
    "options.32.2" =
      let
        override = pkgs.writeShellScriptBin "ojuny-console-settings" "exit 0";
        n = nixos [
          unfree
          (console {
            enable = true;
            settings = {
              enable = true;
              root = "/tmp/root";
              package = override;
            };
          })
        ];
        h = hm [
          (console {
            enable = true;
            settings = {
              enable = true;
              root = "/tmp/root";
              package = override;
            };
          })
        ];
        nWrappers = builtins.filter (
          package: packageName package == "ojuny-console-settings"
        ) n.environment.systemPackages;
        hWrappers = builtins.filter (
          package: packageName package == "ojuny-console-settings"
        ) h.home.packages;
        nWrapper = builtins.elemAt nWrappers 1;
        hWrapper = builtins.elemAt hWrappers 1;
      in
      assert builtins.length nWrappers == 2 && builtins.length hWrappers == 2;
      runCheck "options.32.2" ''
        grep -F '${override}/bin/ojuny-console-settings' ${nWrapper}/bin/ojuny-console-settings
        grep -F '${override}/bin/ojuny-console-settings' ${hWrapper}/bin/ojuny-console-settings
        ! grep -F '${settingsPkg}/bin/ojuny-console-settings' ${nWrapper}/bin/ojuny-console-settings
        touch $out
      '';

    # INVENTORY: options.33.1
    "options.33.1" = (opts [ ]).desktop.ojuny.console.shortcut.enable == true;

    # INVENTORY: options.33.2
    "options.33.2" =
      let
        n = nixos [
          unfree
          (console {
            enable = true;
            settings = {
              enable = true;
              root = "/tmp/root";
            };
            shortcut.enable = false;
          })
        ];
        h = hm [
          (console {
            enable = true;
            settings = {
              enable = true;
              root = "/tmp/root";
            };
            shortcut.enable = false;
          })
        ];
      in
      !(n.systemd.user.services ? ojuny-console-shortcut)
      && !(h.systemd.user.services ? ojuny-console-shortcut);

    # INVENTORY: options.34.1
    "options.34.1" = (opts [ ]).desktop.ojuny.console.shortcut.name == "Ojuny Settings";

    # ------------------------------------------------------------------ nixos
    # INVENTORY: nixos.1.1
    "nixos.1.1" =
      let
        c = nixos [ (console { enable = false; }) ];
      in
      c.security.polkit.enable == false
      && c.programs.xwayland.enable == false
      && c.services.graphical-desktop.enable == false;

    # INVENTORY: nixos.1.2
    "nixos.1.2" =
      (nixos [
        unfree
        (console { enable = true; })
      ]).security.polkit.enable == true;

    # INVENTORY: nixos.1.3
    "nixos.1.3" =
      let
        c = nixos [
          unfree
          (console { enable = true; })
        ];
      in
      c.programs.xwayland.enable == true && c.services.graphical-desktop.enable == true;

    # INVENTORY: nixos.1.4
    "nixos.1.4" =
      let
        c = nixos [
          unfree
          {
            desktop.ojuny.console.enable = true;
            security.polkit.enable = false;
            programs.xwayland.enable = false;
            services.graphical-desktop.enable = false;
          }
        ];
      in
      c.security.polkit.enable == false
      && c.programs.xwayland.enable == false
      && c.services.graphical-desktop.enable == false;

    # INVENTORY: nixos.1.5
    "nixos.1.5" =
      lib.hasInfix "self.modules.nixos.ojuny-console-options" (
        builtins.readFile ../../modules/nixos/default.nix
      )
      && self.modules.nixos ? ojuny-console-options;

    # INVENTORY: nixos.2.2
    "nixos.2.2" =
      (nixos [
        (console {
          enable = true;
          session.name = "console";
        })
      ]).services.displayManager.defaultSession == "console";

    # INVENTORY: nixos.2.3
    "nixos.2.3" =
      (nixos [
        unfree
        {
          desktop.ojuny.console.enable = true;
          services.displayManager.defaultSession = "gnome";
        }
      ]).services.displayManager.defaultSession == "gnome";

    # INVENTORY: nixos.2.4
    "nixos.2.4" =
      (nixos [
        unfree
        (console { enable = false; })
      ]).services.displayManager.sessionPackages == [ ];

    # INVENTORY: nixos.4.1
    "nixos.4.1" =
      let
        c = nixos [
          unfree
          (console {
            enable = true;
            autoLogin.enable = true;
            autoLogin.user = "player";
          })
        ];
      in
      c.services.displayManager.autoLogin.enable == true
      && c.services.displayManager.autoLogin.user == "player";

    # INVENTORY: nixos.4.2
    "nixos.4.2" =
      (nixos [
        unfree
        (console {
          enable = true;
          autoLogin.enable = false;
        })
      ]).services.displayManager.autoLogin.enable != true;

    # INVENTORY: nixos.4.3
    "nixos.4.3" =
      (nixos [
        unfree
        (console {
          enable = true;
          autoLogin.enable = true;
          autoLogin.user = "Game User";
        })
      ]).services.displayManager.autoLogin.user == "Game User";

    # INVENTORY: nixos.5.1
    "nixos.5.1" =
      let
        cfg = nixos [
          unfree
          {
            desktop.ojuny.console.enable = true;
            programs.steam.enable = true;
            programs.steam.gamescopeSession.enable = true;
          }
        ];
      in
      !(holds cfg)
      && hasMessage cfg "Disable programs.steam.gamescopeSession"
      && hasMessage cfg "writes steam.desktop";

    # INVENTORY: nixos.5.2
    "nixos.5.2" =
      let
        cfg = nixos [
          unfree
          {
            desktop.ojuny.console.enable = true;
            programs.steam.gamescopeSession.enable = false;
          }
        ];
      in
      cfg.services.displayManager.defaultSession == "ojuny-console" && holds cfg;

    # INVENTORY: nixos.5.3
    "nixos.5.3" =
      let
        cfg = nixos [
          unfree
          (console { enable = true; })
        ];
      in
      cfg.desktop.ojuny.console.enable == true && holds cfg;

    # INVENTORY: nixos.6.1
    "nixos.6.1" =
      let
        cfg = nixos [
          unfree
          (console {
            enable = true;
            autoLogin.enable = true;
          })
        ];
      in
      !(holds cfg)
      && hasMessage cfg "desktop.ojuny.console.autoLogin.user must be set when autoLogin is enabled.";

    # INVENTORY: nixos.6.3
    "nixos.6.3" =
      let
        cfg = nixos [
          unfree
          (console {
            enable = true;
            autoLogin.enable = false;
          })
        ];
      in
      cfg.desktop.ojuny.console.enable == true && holds cfg;

    # INVENTORY: nixos.7.1
    "nixos.7.1" =
      let
        cfg = nixos [
          unfree
          (console {
            enable = true;
            session.name = "steam";
          })
        ];
      in
      !(holds cfg)
      && hasMessage cfg "desktop.ojuny.console.session.name must not be \"steam\""
      && hasMessage cfg "steam.desktop";

    # INVENTORY: nixos.7.2
    "nixos.7.2" =
      let
        cfg = nixos [
          unfree
          (console {
            enable = true;
            session.name = "console";
          })
        ];
      in
      cfg.services.displayManager.defaultSession == "console" && holds cfg;

    # INVENTORY: nixos.7.3
    "nixos.7.3" =
      let
        cfg = nixos [
          unfree
          (console {
            enable = false;
            session.name = "steam";
          })
        ];
      in
      cfg.desktop.ojuny.console.enable == false && holds cfg;

    # INVENTORY: nixos.8.1
    "nixos.8.1" =
      (nixos [
        unfree
        (console { enable = true; })
      ]).programs.steam.enable == true;

    # INVENTORY: nixos.8.2
    "nixos.8.2" =
      (nixos [
        unfree
        {
          desktop.ojuny.console = {
            enable = true;
            steam.package = fakeSteam;
          };
        }
      ]).programs.steam.package.pname == "hello";

    # INVENTORY: nixos.8.3
    "nixos.8.3" =
      (nixos [
        unfree
        (console {
          enable = true;
          millennium.enable = true;
          steam.package = null;
        })
      ]).programs.steam.package.drvPath == referenceMillennium.programs.steam.package.drvPath;

    # INVENTORY: nixos.8.4
    "nixos.8.4" =
      (nixos [
        unfree
        (console {
          enable = true;
          millennium.enable = false;
          steam.package = null;
        })
      ]).programs.steam.package.pname == "steam";

    # INVENTORY: nixos.8.5
    "nixos.8.5" =
      let
        on = nixos [
          unfree
          (console {
            enable = true;
            millennium.enable = true;
          })
        ];
        off = nixos [
          unfree
          (console {
            enable = true;
            millennium.enable = false;
          })
        ];
      in
      builtins.length on.nixpkgs.overlays == builtins.length off.nixpkgs.overlays + 1;

    # INVENTORY: nixos.8.6
    "nixos.8.6" =
      (nixos [
        unfree
        {
          desktop.ojuny.console = {
            enable = true;
            millennium.enable = true;
          };
          programs.steam.package = fakeSteam;
        }
      ]).programs.steam.package.pname == "hello";

    # INVENTORY: nixos.9.1
    "nixos.9.1" =
      let
        cfg = nixos [
          unfree
          ({ pkgs, ... }: {
            desktop.ojuny.console = {
              enable = true;
              steam.extraCompatPackages = [ pkgs.hello ];
            };
          })
        ];
      in
      map (package: package.pname) cfg.programs.steam.extraCompatPackages == [ "hello" ];

    # INVENTORY: nixos.9.2
    "nixos.9.2" =
      (nixos [
        unfree
        (console {
          enable = true;
          steam.remotePlay = true;
        })
      ]).programs.steam.remotePlay.openFirewall == true;

    # INVENTORY: nixos.9.3
    "nixos.9.3" =
      (nixos [
        unfree
        (console {
          enable = true;
          steam.remotePlay = false;
        })
      ]).programs.steam.remotePlay.openFirewall == false;

    # INVENTORY: nixos.10.1
    "nixos.10.1" =
      (nixos [
        unfree
        (console {
          enable = true;
          input.steamHardware = true;
        })
      ]).hardware.steam-hardware.enable == true;

    # INVENTORY: nixos.10.2
    "nixos.10.2" =
      (nixos [
        unfree
        (console {
          enable = true;
          input.steamHardware = false;
        })
        { programs.steam.enable = false; }
      ]).hardware.steam-hardware.enable == false;

    # INVENTORY: nixos.10.3
    "nixos.10.3" =
      (nixos [
        unfree
        (console { enable = true; })
      ]).environment.sessionVariables.NIXOS_OZONE_WL == "1";

    # INVENTORY: nixos.10.4
    "nixos.10.4" =
      (nixos [
        unfree
        {
          desktop.ojuny.console.enable = true;
          environment.sessionVariables.NIXOS_OZONE_WL = "0";
        }
      ]).environment.sessionVariables.NIXOS_OZONE_WL == "0";

    # INVENTORY: nixos.11.1
    "nixos.11.1" = rejects (
      (nixos [
        unfree
        {
          desktop.ojuny.console.enable = true;
          programs.gamescope.enable = false;
        }
      ]).programs.gamescope.enable
    );

    # INVENTORY: nixos.11.2
    "nixos.11.2" =
      let
        c = nixos [
          unfree
          (console { enable = true; })
        ];
      in
      c.hardware.graphics.enable == true && c.hardware.graphics.enable32Bit == true;

    # INVENTORY: nixos.11.3
    "nixos.11.3" =
      (nixos [
        unfree
        {
          desktop.ojuny.console.enable = true;
          programs.steam.enable = false;
          hardware.graphics.enable = false;
        }
      ]).hardware.graphics.enable == false;

    # INVENTORY: nixos.11.4
    "nixos.11.4" =
      let
        c = nixos [
          unfree
          (console { enable = false; })
        ];
      in
      c.hardware.graphics.enable == false && c.programs.gamescope.enable == false;

    # INVENTORY: nixos.12.1
    "nixos.12.1" =
      (nixos [
        unfree
        (console {
          enable = true;
          audio.sink = "sink1";
        })
      ]).environment.sessionVariables.PULSE_SINK == "sink1";

    # INVENTORY: nixos.12.2
    "nixos.12.2" =
      (nixos [
        unfree
        (console {
          enable = true;
          audio.channelLayout = "stereo";
        })
      ]).environment.sessionVariables.PULSE_CHANNEL_MAP == "stereo";

    # INVENTORY: nixos.12.3
    "nixos.12.3" =
      let
        vars =
          (nixos [
            unfree
            (console {
              enable = true;
              audio = {
                sink = "sink1";
                channelLayout = "stereo";
              };
            })
          ]).environment.sessionVariables;
      in
      vars.PULSE_SINK == "sink1" && vars.PULSE_CHANNEL_MAP == "stereo";

    # INVENTORY: nixos.12.4
    "nixos.12.4" =
      let
        vars =
          (nixos [
            unfree
            (console { enable = true; })
          ]).environment.sessionVariables;
      in
      !(vars ? PULSE_SINK) && !(vars ? PULSE_CHANNEL_MAP);

    # INVENTORY: nixos.13.1
    "nixos.13.1" =
      let
        rules =
          (nixos [
            unfree
            (console {
              enable = true;
              input.extraUdevRules = "SUBSYSTEM==\"input\", MODE=\"0660\"";
            })
          ]).services.udev.extraRules;
      in
      lib.hasInfix "SUBSYSTEM==\"input\", MODE=\"0660\"" rules;

    # INVENTORY: nixos.13.2
    "nixos.13.2" =
      let
        rules =
          (nixos [
            unfree
            (console { enable = true; })
          ]).services.udev.extraRules;
      in
      !(lib.hasInfix "SUBSYSTEM==\"input\", MODE=\"0660\"" rules);

    # INVENTORY: nixos.13.3
    "nixos.13.3" =
      let
        rules = "SUBSYSTEM==\"input\", MODE=\"0660\"\nSUBSYSTEM==\"usb\", MODE=\"0660\"";
      in
      lib.hasInfix rules (
        nixos [
          unfree
          (console {
            enable = true;
            input.extraUdevRules = rules;
          })
        ]
      ).services.udev.extraRules;

    # INVENTORY: nixos.14.1
    "nixos.14.1" =
      (nixos [
        unfree
        (console {
          enable = true;
          power.idleAction = "suspend";
        })
      ]).services.logind.settings.Login.IdleAction == "suspend";

    # INVENTORY: nixos.14.2
    "nixos.14.2" =
      (nixos [
        unfree
        (console {
          enable = true;
          power.idleAction = null;
        })
      ]).services.logind.settings.Login.IdleAction == "ignore";

    # INVENTORY: nixos.14.3
    "nixos.14.3" =
      (nixos [
        unfree
        (console {
          enable = true;
          power.idleDelay = 90;
        })
      ]).services.logind.settings.Login.IdleActionSec == "90s";

    # INVENTORY: nixos.14.4
    "nixos.14.4" =
      (nixos [
        unfree
        (console {
          enable = true;
          power.lidSwitch = "poweroff";
        })
      ]).services.logind.settings.Login.HandleLidSwitch == "poweroff";

    # INVENTORY: nixos.15.1
    "nixos.15.1" =
      let
        combos = lib.cartesianProduct {
          enable = [
            true
            false
          ];
          millenniumEnable = [
            true
            false
          ];
          theme = [
            true
            false
          ];
        };
        fixture =
          combo:
          console {
            inherit (combo) enable;
            millennium = {
              enable = combo.millenniumEnable;
              theme = combo.theme;
            };
          };
      in
      lib.all (
        combo:
        let
          service =
            (nixos [
              unfree
              (fixture combo)
            ]).systemd.user.services
              ? ojuny-console-theme;
        in
        service == (combo.enable && combo.millenniumEnable && combo.theme)
      ) combos;

    # INVENTORY: nixos.15.2
    "nixos.15.2" =
      let
        unit =
          (nixos [
            unfree
            (console {
              enable = true;
              millennium.enable = true;
            })
          ]).systemd.user.services.ojuny-console-theme;
      in
      unit.wantedBy == [ "default.target" ] && unit.before == [ "graphical-session.target" ];

    # INVENTORY: nixos.15.3
    "nixos.15.3" =
      let
        unit =
          (nixos [
            unfree
            (console {
              enable = true;
              millennium.enable = true;
            })
          ]).systemd.user.services.ojuny-console-theme;
      in
      unit.serviceConfig.Type == "oneshot" && unit.serviceConfig.RemainAfterExit == true;

    # INVENTORY: nixos.15.5
    "nixos.15.5" =
      let
        triggers =
          (nixos [
            unfree
            (console {
              enable = true;
              millennium.enable = true;
            })
          ]).systemd.user.services.ojuny-console-theme.restartTriggers;
      in
      builtins.length triggers == 2
      && lib.any (trigger: lib.hasInfix "ojuny-console-theme-" (toString trigger)) triggers
      && lib.any (trigger: packageName trigger == "ojuny-console-theme-service") triggers;

    # INVENTORY: nixos.16.1
    "nixos.16.1" =
      hasPackage "ojuny-console-settings"
        (nixos [
          unfree
          (console {
            enable = true;
            settings = {
              enable = true;
              root = "/tmp/root";
              package = null;
            };
          })
        ]).environment.systemPackages;

    # INVENTORY: nixos.16.2
    "nixos.16.2" =
      let
        packages =
          (nixos [
            unfree
            (console {
              enable = true;
              settings = {
                enable = true;
                root = "/tmp/root";
                package = pkgs.hello;
              };
            })
          ]).environment.systemPackages;
      in
      hasPackage "hello" packages && countPackage "ojuny-console-settings" packages == 1;

    # INVENTORY: nixos.16.3
    "nixos.16.3" =
      let
        on = nixos [
          unfree
          (console {
            enable = true;
            settings.enable = true;
            settings.root = "/tmp/root";
          })
        ];
        off = nixos [
          unfree
          (console {
            enable = true;
            settings.enable = false;
            settings.root = "/tmp/root";
          })
        ];
      in
      hasPackage "ojuny-console-settings" on.environment.systemPackages
      && !(hasPackage "ojuny-console-settings" off.environment.systemPackages);

    # INVENTORY: nixos.16.4
    "nixos.16.4" =
      let
        withRoot = nixos [
          unfree
          (console {
            enable = true;
            settings.enable = true;
            settings.root = "/tmp/root";
          })
        ];
        noRoot = nixos [
          unfree
          (console {
            enable = true;
            settings.enable = true;
            settings.root = null;
          })
        ];
      in
      countPackage "ojuny-console-settings" withRoot.environment.systemPackages == 2
      && countPackage "ojuny-console-settings" noRoot.environment.systemPackages == 1;

    # INVENTORY: nixos.17.1
    "nixos.17.1" =
      let
        fixture =
          settings: settingsRoot: shortcut:
          console {
            enable = true;
            settings = {
              enable = settings;
              root = settingsRoot;
            };
            shortcut.enable = shortcut;
          };
        exists =
          extra:
          (nixos [
            unfree
            (fixture extra.settings extra.root extra.shortcut)
          ]).systemd.user.services
            ? ojuny-console-shortcut;
      in
      exists {
        settings = true;
        root = "/tmp/root";
        shortcut = true;
      }
      && !(exists {
        settings = false;
        root = "/tmp/root";
        shortcut = true;
      })
      && !(exists {
        settings = true;
        root = "/tmp/root";
        shortcut = false;
      })
      && !(exists {
        settings = true;
        root = null;
        shortcut = true;
      });

    # INVENTORY: nixos.17.2
    "nixos.17.2" =
      let
        unit =
          (nixos [
            unfree
            (console {
              enable = true;
              settings = {
                enable = true;
                root = "/tmp/root";
              };
            })
          ]).systemd.user.services.ojuny-console-shortcut;
      in
      unit.wantedBy == [ "default.target" ] && unit.before == [ "graphical-session.target" ];

    # INVENTORY: nixos.17.4
    "nixos.17.4" =
      let
        unit =
          (nixos [
            unfree
            (console {
              enable = true;
              settings = {
                enable = true;
                root = "/tmp/root";
              };
            })
          ]).systemd.user.services.ojuny-console-shortcut;
      in
      unit.serviceConfig.Type == "oneshot" && unit.serviceConfig.RemainAfterExit == true;

    # INVENTORY: nixos.17.5
    "nixos.17.5" =
      let
        triggers =
          (nixos [
            unfree
            (console {
              enable = true;
              settings = {
                enable = true;
                root = "/tmp/root";
              };
            })
          ]).systemd.user.services.ojuny-console-shortcut.restartTriggers;
      in
      builtins.length triggers == 2
      && lib.any (trigger: packageName trigger == "ojuny-console-settings") triggers
      && lib.any (trigger: packageName trigger == "ojuny-console-shortcut-service") triggers;

    # ------------------------------------------------------------------- home
    # INVENTORY: home.1.2
    "home.1.2" =
      let
        h = hm [ (console { enable = false; }) ];
        baseline = hmWith [ ] [ ];
      in
      builtins.length h.home.packages == builtins.length baseline.home.packages
      && builtins.attrNames h.home.file == builtins.attrNames baseline.home.file
      && builtins.attrNames h.systemd.user.services == builtins.attrNames baseline.systemd.user.services;

    # INVENTORY: home.1.3
    "home.1.3" =
      rejects
        (hm [
          (console {
            enable = true;
            session.name = "steam";
          })
        ]).desktop.ojuny.console.enable
      && lib.hasInfix "desktop.ojuny.console.session.name must not be \\\"steam\\\"" (
        builtins.readFile ../../modules/home-manager/default.nix
      )
      && lib.hasInfix "steam.desktop" (builtins.readFile ../../modules/home-manager/default.nix);

    # INVENTORY: home.1.4
    "home.1.4" =
      let
        cfg = hm [
          (console {
            enable = true;
            session.name = "console";
          })
        ];
      in
      cfg.desktop.ojuny.console.enable == true && holds cfg;

    # INVENTORY: home.2.1
    "home.2.1" =
      let
        names =
          packageNames
            (hm [
              (console {
                enable = true;
                steam.package = null;
              })
            ]).home.packages;
      in
      lib.elem "gamescope" names && lib.elem "steam" names;

    # INVENTORY: home.2.2
    "home.2.2" =
      let
        h = hm [
          (console {
            enable = true;
            millennium.enable = true;
            steam.package = null;
          })
        ];
      in
      builtins.any (package: package.drvPath == millenniumPackage.drvPath) h.home.packages
      && !(builtins.any (package: package.drvPath == hmPkgs.steam.drvPath) h.home.packages);

    # INVENTORY: home.2.3
    "home.2.3" =
      let
        names =
          packageNames
            (hm [
              (console {
                enable = true;
                millennium.enable = true;
                steam.package = pkgs.hello;
              })
            ]).home.packages;
      in
      lib.elem "hello" names && !(lib.elem "steam" names) && !(lib.elem "millennium-steam" names);

    # INVENTORY: home.2.4
    "home.2.4" =
      let
        on = hm [
          (console {
            enable = true;
            settings.enable = true;
            settings.root = "/tmp/root";
          })
        ];
        off = hm [
          (console {
            enable = true;
            settings.enable = false;
            settings.root = "/tmp/root";
          })
        ];
      in
      hasPackage "ojuny-console-settings" on.home.packages
      && !(hasPackage "ojuny-console-settings" off.home.packages);

    # INVENTORY: home.3.1
    "home.3.1" = (hm [ (console { enable = true; }) ]).home.file ? ${desktopFile "ojuny-console"};

    # INVENTORY: home.3.2
    "home.3.2" =
      let
        source = hmFile (hm [ (console { enable = true; }) ]) (desktopFile "ojuny-console");
      in
      lib.hasPrefix "/nix/store/" source
      && lib.hasSuffix "/share/wayland-sessions/ojuny-console.desktop" source;

    # INVENTORY: home.3.3
    "home.3.3" =
      (hm [
        (console {
          enable = true;
          session.name = "console";
        })
      ]).home.file
        ? ${desktopFile "console"};

    # INVENTORY: home.3.4
    "home.3.4" =
      let
        names = builtins.attrNames (hm [ (console { enable = true; }) ]).home.file;
      in
      builtins.filter (name: builtins.match "/usr/share.*" name != null) names == [ ];

    # INVENTORY: home.3.5
    "home.3.5" =
      let
        source = hmFile (hm [ (console { enable = true; }) ]) (desktopFile "ojuny-console");
      in
      runCheck "home.3.5" ''
        grep -F 'Comment=Ojuny Console (Steam Big Picture, Home Manager)' ${source}
        grep -F 'DesktopNames=gamescope;' ${source}
        grep -F 'Type=Application' ${source}
        grep -F '/bin/ojuny-console-session' ${source}
        touch $out
      '';

    # INVENTORY: home.4.1
    "home.4.1" =
      let
        on = hm [
          (console {
            enable = true;
            audio.sink = "sink1";
          })
        ];
        off = hm [
          (console {
            enable = true;
            audio.sink = null;
          })
        ];
      in
      on.home.sessionVariables ? PULSE_SINK && !(off.home.sessionVariables ? PULSE_SINK);

    # INVENTORY: home.4.2
    "home.4.2" =
      let
        on = hm [
          (console {
            enable = true;
            audio.channelLayout = "stereo";
          })
        ];
        off = hm [
          (console {
            enable = true;
            audio.channelLayout = null;
          })
        ];
      in
      on.home.sessionVariables ? PULSE_CHANNEL_MAP && !(off.home.sessionVariables ? PULSE_CHANNEL_MAP);

    # INVENTORY: home.4.3
    "home.4.3" = (hm [ (console { enable = true; }) ]).home.sessionVariables.NIXOS_OZONE_WL == "1";

    # INVENTORY: home.5.1
    "home.5.1" =
      let
        fixture =
          enableTheme:
          console {
            enable = true;
            millennium.enable = true;
            millennium.theme = enableTheme;
          };
      in
      lib.all
        (
          theme:
          let
            service = (hm [ (fixture theme) ]).systemd.user.services ? ojuny-console-theme;
          in
          service == theme
        )
        [
          true
          false
        ]
      && !(
        (hm [
          (console {
            enable = true;
            millennium.enable = false;
            millennium.theme = true;
          })
        ]).systemd.user.services
          ? ojuny-console-theme
      );

    # INVENTORY: home.5.2
    "home.5.2" =
      let
        unit =
          (hm [
            (console {
              enable = true;
              millennium.enable = true;
            })
          ]).systemd.user.services.ojuny-console-theme;
      in
      unit.Unit.Before == [ "graphical-session.target" ] && unit.Install.WantedBy == [ "default.target" ];

    # INVENTORY: home.5.3
    "home.5.3" =
      let
        unit =
          (hm [
            (console {
              enable = true;
              millennium.enable = true;
            })
          ]).systemd.user.services.ojuny-console-theme;
      in
      lib.any (
        argument: lib.hasInfix "ojuny-console-theme-service" (toString argument)
      ) unit.Service.ExecStart;

    # INVENTORY: home.5.4
    "home.5.4" =
      !(
        (hm [
          (console {
            enable = true;
            millennium.enable = false;
            millennium.theme = true;
          })
        ]).systemd.user.services
          ? ojuny-console-theme
      );

    # INVENTORY: home.6.1
    "home.6.1" =
      let
        fixture =
          settings: settingsRoot: shortcut:
          console {
            enable = true;
            settings = {
              enable = settings;
              root = settingsRoot;
            };
            shortcut.enable = shortcut;
          };
        exists =
          extra:
          (hm [ (fixture extra.settings extra.root extra.shortcut) ]).systemd.user.services
            ? ojuny-console-shortcut;
      in
      exists {
        settings = true;
        root = "/tmp/root";
        shortcut = true;
      }
      && !(exists {
        settings = false;
        root = "/tmp/root";
        shortcut = true;
      })
      && !(exists {
        settings = true;
        root = "/tmp/root";
        shortcut = false;
      })
      && !(exists {
        settings = true;
        root = null;
        shortcut = true;
      });

    # INVENTORY: home.6.2
    "home.6.2" =
      let
        unit =
          (hm [
            (console {
              enable = true;
              settings = {
                enable = true;
                root = "/tmp/root";
              };
            })
          ]).systemd.user.services.ojuny-console-shortcut;
      in
      unit.Unit.Before == [ "graphical-session.target" ];

    # INVENTORY: home.6.4
    "home.6.4" =
      !(
        (hm [
          (console {
            enable = true;
            settings = {
              enable = true;
              root = null;
            };
            shortcut.enable = true;
          })
        ]).systemd.user.services
          ? ojuny-console-shortcut
      );

    # INVENTORY: home.6.5
    "home.6.5" =
      let
        unit =
          (hm [
            (console {
              enable = true;
              settings = {
                enable = true;
                root = "/tmp/root";
              };
            })
          ]).systemd.user.services.ojuny-console-shortcut;
      in
      unit.Install.WantedBy == [ "default.target" ];

    # INVENTORY: home.7.1
    "home.7.1" =
      hasPackage "ojuny-console-settings"
        (hm [
          (console {
            enable = true;
            settings = {
              enable = true;
              root = "/tmp/root";
              package = null;
            };
          })
        ]).home.packages;

    # INVENTORY: home.7.2
    "home.7.2" =
      let
        packages =
          (hm [
            (console {
              enable = true;
              settings = {
                enable = true;
                root = "/tmp/root";
                package = pkgs.hello;
              };
            })
          ]).home.packages;
      in
      hasPackage "hello" packages && countPackage "ojuny-console-settings" packages == 1;

    # INVENTORY: home.7.3
    "home.7.3" =
      let
        withRoot = hm [
          (console {
            enable = true;
            settings.enable = true;
            settings.root = "/tmp/root";
          })
        ];
        noRoot = hm [
          (console {
            enable = true;
            settings.enable = true;
            settings.root = null;
          })
        ];
      in
      countPackage "ojuny-console-settings" withRoot.home.packages == 2
      && countPackage "ojuny-console-settings" noRoot.home.packages == 1;

    # INVENTORY: home.8.1
    "home.8.1" =
      let
        h = hm [
          (console {
            enable = true;
            autoLogin.enable = true;
            autoLogin.user = "player";
          })
        ];
      in
      (h.services.displayManager or null) == null && (h.services.getty or null) == null;

    # INVENTORY: home.8.2
    "home.8.2" =
      let
        h = hm [
          (console {
            enable = true;
            power = {
              idleAction = "suspend";
              idleDelay = 60;
              lidSwitch = "poweroff";
            };
          })
        ];
      in
      (h.services.logind or "unset") == "unset";

    # INVENTORY: home.8.3
    "home.8.3" =
      let
        h = hm [
          (console {
            enable = true;
            steam.extraCompatPackages = [ pkgs.hello ];
          })
        ];
      in
      (h.programs.steam or "unset") == "unset";

    # INVENTORY: home.8.4
    "home.8.4" =
      let
        h = hm [
          (console {
            enable = true;
            input.steamHardware = true;
            input.extraUdevRules = "SUBSYSTEM==\"input\", MODE=\"0660\"";
          })
        ];
      in
      (h.hardware.steam-hardware or null) == null && (h.services.udev or null) == null;

    # INVENTORY: home.8.5
    "home.8.5" =
      let
        h = hm [
          (console {
            enable = true;
            steam.remotePlay = true;
          })
        ];
      in
      (h.programs.steam or null) == null && (h.networking.firewall or null) == null;

    # ---------------------------------------------------------------- session
    # INVENTORY: session.1.5
    "session.1.5" = runCheck "session.1.5" ''
      test -x ${sessionPkg}/bin/ojuny-console-session
      touch $out
    '';

    # INVENTORY: session.2.4
    "session.2.4" = sessionPkg.name == "ojuny-console-session";

    # INVENTORY: session.5.3
    "session.5.3" =
      let
        wrapper = (pkgs.callPackage ../../packages/console-session { gamescope = pkgs.gamescope; }) { };
      in
      runCheck "session.5.3" ''
        grep -F '${pkgs.gamescope}' ${wrapper}/bin/ojuny-console-session
        touch $out
      '';

    # INVENTORY: session.7.2
    "session.7.2" =
      let
        session = (import ../../lib/mk-session.nix { inherit lib pkgs; }) {
          name = "console";
          comment = "x";
          exec = "/bin/true";
        };
      in
      session.providedSessions == [ "console" ];

    # ------------------------------------------------------------------ theme
    # INVENTORY: theme.1.1
    "theme.1.1" =
      let
        fixture = builtins.listToAttrs (
          map (key: {
            name = key;
            value = "000000";
          }) colorLib.keys
        );
      in
      builtins.attrNames (colorLib.fromStylix fixture) == colorLib.keys;

    # INVENTORY: theme.1.2
    "theme.1.2" =
      let
        fixture = builtins.listToAttrs (
          map (key: {
            name = key;
            value = if key == "base00" then "1a1b26" else "000000";
          }) colorLib.keys
        );
      in
      (colorLib.fromStylix fixture).base00 == "#1a1b26";

    # INVENTORY: theme.1.3
    "theme.1.3" =
      let
        n = nixos [
          unfree
          (console {
            enable = true;
            millennium.enable = true;
          })
        ];
        h = hm [
          (console {
            enable = true;
            millennium.enable = true;
          })
        ];
        nService = n.systemd.user.services.ojuny-console-theme.serviceConfig.ExecStart;
        hService = builtins.head h.systemd.user.services.ojuny-console-theme.Service.ExecStart;
      in
      runCheck "theme.1.3" ''
        grep -F '${expectedTheme}' ${nService}
        grep -F '${expectedTheme}' ${hService}
        grep -F -- '--SystemAccentColor: #7aa2f7' ${expectedTheme}/share/millennium/themes/ojuny-console/bigpicture.custom.css
        grep -F -- '--SystemAccentColor: #7aa2f7' ${expectedTheme}/share/millennium/themes/ojuny-console/webkit.css
        touch $out
      '';

    # INVENTORY: theme.1.4
    "theme.1.4" = colorLib.palette == defaults.palette;

    # INVENTORY: theme.6.4
    "theme.6.4" =
      let
        other = (
          (pkgs.callPackage ../../packages/millennium-theme { }) {
            name = "other";
            colors = colorLib.palette;
            accent = null;
          }
        );
      in
      runCheck "theme.6.4" ''
        test -d ${other}/share/millennium/themes/other
        test ! -e ${other}/share/millennium/themes/ojuny-console
        touch $out
      '';

    # --------------------------------------------------------------- settings
    # INVENTORY: settings.25.4
    "settings.25.4" = runCheck "settings.25.4" ''
      test -f ${settingsPkg}/share/applications/org.ojuny.ConsoleSettings.desktop
      test "$(stat -c %a ${settingsPkg}/share/applications/org.ojuny.ConsoleSettings.desktop)" = 644
      touch $out
    '';

    # ------------------------------------------------------------ integration
    # INVENTORY: integration.1.1
    "integration.1.1" =
      let
        real = expectedSettings;
        fake = pkgs.callPackage ../../packages/console-settings { nix-settings-gui = pkgs.hello; };
      in
      real.drvPath != fake.drvPath && settingsPkg.drvPath == real.drvPath;

    # INVENTORY: integration.1.3
    "integration.1.3" =
      let
        packages =
          (nixos [
            unfree
            (console {
              enable = true;
              settings.enable = true;
              settings.root = "/tmp/root";
            })
          ]).environment.systemPackages;
      in
      lib.any (package: package.drvPath == expectedSettings.drvPath) packages;

    # INVENTORY: integration.1.4
    "integration.1.4" =
      let
        packages =
          (hm [
            (console {
              enable = true;
              settings.enable = true;
              settings.root = "/tmp/root";
            })
          ]).home.packages;
      in
      lib.any (package: package.drvPath == expectedSettings.drvPath) packages;

    # INVENTORY: integration.2.1
    "integration.2.1" =
      let
        on = nixos [
          unfree
          (console {
            enable = true;
            millennium.enable = true;
          })
        ];
        off = nixos [
          unfree
          (console {
            enable = true;
            millennium.enable = false;
          })
        ];
      in
      builtins.length on.nixpkgs.overlays == builtins.length off.nixpkgs.overlays + 1;

    # INVENTORY: integration.2.2
    "integration.2.2" =
      let
        h = hm [
          (console {
            enable = true;
            millennium.enable = true;
          })
        ];
        selected = builtins.filter (package: package.drvPath == millenniumPackage.drvPath) h.home.packages;
      in
      builtins.length selected == 1;

    # INVENTORY: integration.2.3
    "integration.2.3" =
      let
        n = nixos [
          unfree
          (console {
            enable = true;
            millennium.enable = true;
            steam.package = null;
          })
        ];
        h = hm [
          (console {
            enable = true;
            millennium.enable = true;
            steam.package = null;
          })
        ];
      in
      n.programs.steam.package.drvPath == referenceMillennium.programs.steam.package.drvPath
      && builtins.any (package: package.drvPath == millenniumPackage.drvPath) h.home.packages;

    # INVENTORY: integration.2.4
    "integration.2.4" = builtins.isFunction self.inputs.millennium.overlays.default;
  };
in
builtins.mapAttrs (id: value: if builtins.isBool value then check id value else value) allChecks
