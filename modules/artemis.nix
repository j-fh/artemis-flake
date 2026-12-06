self:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.artemis;
in
{
  options.programs.artemis = {
    enable = lib.mkEnableOption "Artemis, profile-based RGB lighting control";

    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.artemis;
      defaultText = lib.literalExpression "artemis-flake.packages.\${system}.artemis";
      description = "The Artemis package to install.";
    };

    autostart = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Start Artemis minimized to the tray when the graphical session starts
        (XDG autostart; works with KDE, GNOME, Hyprland with xdg-autostart, etc.).
      '';
    };

    hidrawAccess = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Add a udev rule that gives the user logged in at the seat (uaccess) access
        to all `/dev/hidraw*` devices. Most Artemis device plugins talk to keyboards,
        mice and controllers directly over HID and need this.
      '';
    };

    inputUsers = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "alice" ];
      description = ''
        Users to add to the `input` group. Artemis reads keyboard and mouse
        input from `/dev/input/event*` (for reactive effects and hotkeys).
        Note: members of `input` can read all input events.
      '';
    };

    openrgb = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Also enable the OpenRGB server (`services.hardware.openrgb`). Artemis
        can use it as a device provider through the OpenRGB plugin from the
        workshop, which covers many motherboards, RAM modules and GPUs.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];

    # The rule gets a low number so it applies before 73-seat-late.rules,
    # where the uaccess tag is evaluated.
    services.udev.packages = lib.mkIf cfg.hidrawAccess [
      (pkgs.writeTextFile {
        name = "artemis-udev-rules";
        destination = "/etc/udev/rules.d/70-artemis-hidraw.rules";
        text = ''
          KERNEL=="hidraw*", SUBSYSTEM=="hidraw", TAG+="uaccess"
        '';
      })
    ];

    users.users = lib.genAttrs cfg.inputUsers (_: {
      extraGroups = [ "input" ];
    });

    services.hardware.openrgb.enable = lib.mkIf cfg.openrgb true;

    environment.etc."xdg/autostart/artemis.desktop" = lib.mkIf cfg.autostart {
      text = ''
        [Desktop Entry]
        Type=Application
        Name=Artemis
        Icon=artemis
        Exec=${lib.getExe cfg.package} --autorun --minimized
        X-GNOME-Autostart-enabled=true
      '';
    };
  };
}
