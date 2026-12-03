{ inputs }:

{ config, lib, pkgs, ... }:

let
  hyprnadInputs = inputs;
  hyprland = inputs.hyprland;

  cfg = config.modules.hyprland;
  system = pkgs.stdenv.hostPlatform.system;

  hyprPkgs = hyprland.packages.${system};
  hyprPackage = hyprPkgs.hyprland;
  hyprNixpkgs = hyprland.inputs.nixpkgs.legacyPackages.${system};

  deviceBattery = pkgs.writeShellScriptBin "device-battery" ''
    export PATH=${lib.makeBinPath [ pkgs.coreutils pkgs.upower pkgs.headsetcontrol ]}:$PATH
    exec ${pkgs.ruby}/bin/ruby ${./bin/device-battery.rb} "$@"
  '';

  hyprgamma = pkgs.callPackage
    ({ lib, cmake, nlohmann_json, hyprlandPlugins, ... }:
      hyprlandPlugins.mkHyprlandPlugin {
        pluginName = "hyprgamma";
        version = "1.0.2";

        hyprland = hyprPackage;
        src = hyprnadInputs."hyprgamma-src";

        nativeBuildInputs = [ cmake ];
        buildInputs = [ nlohmann_json ];

        meta = {
          description = "Per-monitor gamma control for Hyprland";
          license = lib.licenses.bsd3;
          platforms = lib.platforms.linux;
        };
      }
    ) { };
in
{
  imports = [
    hyprland.nixosModules.default
    ./pypr.nix
    ./host-specific.nix
  ];

  options.modules.hyprland = {
    enable = lib.mkEnableOption "Hyprland desktop module";

    plugins.hyprgamma.enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
    };

    plugins.hyprgrass.enable = lib.mkEnableOption "Hyprgrass touchscreen gestures";

    user = lib.mkOption {
      type = lib.types.str;
      example = "mit";
      description = "User receiving the Hyprland Home Manager configuration";
    };

    configDir = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      description = "Optional writable local hyprnad config checkout";
    };
  };

  config = lib.mkMerge [
    {
      _module.args = {
        inherit hyprland hyprnadInputs;
        paths = { };
      };
    }

    (lib.mkIf cfg.enable {
      # # Point the capability wrapper at the actual ELF binary.
      # security.wrappers.Hyprland.source =
      #   lib.mkForce "${config.programs.hyprland.package}/bin/.Hyprland-wrapped";

      hardware.graphics = {
        package = lib.mkOverride 900 hyprNixpkgs.mesa;
        package32 = lib.mkOverride 900 hyprNixpkgs.pkgsi686Linux.mesa;
      };


      security.pam.services.greetd.enableGnomeKeyring = true;

      nix.settings = {
        substituters = [ "https://hyprland.cachix.org" ];
        trusted-substituters = [ "https://hyprland.cachix.org" ];
        trusted-public-keys = [
          "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
        ];
        trusted-users = [ "root" "@wheel" ];
      };

      services.greetd = {
        enable = true;
        useTextGreeter = true;

        settings.default_session = {
          command =
            let
              desktops = config.services.displayManager.sessionData.desktops;
              sessions = pkgs.linkFarm "tuigreet-sessions" [
                {
                  name = "uwsm-default.desktop";
                  path = "${desktops}/share/wayland-sessions/uwsm-default.desktop";
                }
              ];
            in
              lib.concatStringsSep " " [
                "${pkgs.tuigreet}/bin/tuigreet"
                "--time"
                "--remember"
                "--sessions ${sessions}"
                "--xsessions ${pkgs.emptyDirectory}"
                "--cmd '${pkgs.uwsm}/bin/uwsm start default'"
              ];

          user = "greeter";
        };
      };

      services.displayManager = {
        gdm.enable = false;
        defaultSession = "hyprland-uwsm";
      };

      systemd.services.display-manager.path = [
        pkgs.uwsm
      ];

      programs.hyprland = {
        enable = true;
        withUWSM = true;
        package = hyprPackage;
        portalPackage = hyprPkgs.xdg-desktop-portal-hyprland;
      };

      services.gvfs.enable = true;
      programs.hyprlock.enable = false;

      fonts.packages = [
        pkgs.nerd-fonts.symbols-only
      ];

      environment.systemPackages =
        (with pkgs; [
          swaynotificationcenter
          gnome-themes-extra
          libnotify

          playerctl
          brightnessctl

          loupe
          nautilus
          gnome-firmware
          gnome-calculator
          gnome-disk-utility

          wofi
          waybar
          eww
          wl-clipboard
          grim
          dunst
          xrandr

          hyprpaper
          hyprshot
          hyprpicker
          hypridle
          hyprlock
          hyprpolkitagent
          hyprland-qt-support
          hyprland-protocols
        ])
        ++ lib.optionals (config.networking.hostName == "xeno") [
          deviceBattery
          (pkgs.writeShellScriptBin "headset-status" ''
            export PATH=${lib.makeBinPath [ deviceBattery pkgs.pipewire pkgs.pulseaudio ]}:$PATH
            exec ${pkgs.ruby}/bin/ruby ${./bin/headset-status.rb}
          '')
        ]
        ++ lib.optional cfg.plugins.hyprgamma.enable hyprgamma
        ++ lib.optional cfg.plugins.hyprgrass.enable pkgs.kando
        ++ lib.optional cfg.plugins.hyprgrass.enable inputs.hyprgrass.packages.${system}.default;

      environment.sessionVariables = {
        NIXOS_OZONE_WL = "1";
        NAUTILUS_4_EXTENSION_DIR =
          "${pkgs.nautilus-python}/lib/nautilus/extensions-4";
      };

      environment.pathsToLink = [
        "/share/nautilus-python/extensions"
        "/share/hypr"
      ];

      qt = {
        enable = true;
        platformTheme = "gnome";
        style = "adwaita-dark";
      };

      home-manager.users.${cfg.user} = { config, ... }: {
        xdg.configFile."hypr".source =
          if cfg.configDir == null then
            "${inputs.self}/config/hypr"
          else
            config.lib.file.mkOutOfStoreSymlink cfg.configDir;

        services.hypridle.enable = true;
        services.hyprpaper.enable = cfg.desktopProfile != "default";

        gtk = {
          enable = true;

          theme = {
            name = "Adwaita-dark";
            package = pkgs.gnome-themes-extra;
          };

          gtk3.extraConfig = {
            gtk-application-prefer-dark-theme = 1;
          };

          gtk4.extraConfig = {
            gtk-application-prefer-dark-theme = 1;
          };
        };

        dconf.enable = true;
        dconf.settings = {
          "org/gnome/desktop/interface" = {
            color-scheme = "prefer-dark";
            gtk-theme = "Adwaita-dark";
            font-name = "Adwaita Sans";
          };

          "org/gnome/desktop/wm/preferences" = {
            button-layout = ":";
          };
        };
      };

      services.displayManager.sessionPackages = [
        (
          (pkgs.writeTextDir "share/wayland-sessions/uwsm-default.desktop" ''
            [Desktop Entry]
            Version=1.0
            Name=UWSM (default)
            Exec=${pkgs.uwsm}/bin/uwsm start default
            Type=Application
          '').overrideAttrs (_: {
            passthru.providedSessions = [ "uwsm-default" ];
          })
        )
      ];
    })
  ];
}
