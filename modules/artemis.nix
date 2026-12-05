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
    enable = lib.mkEnableOption "Artemis, profilbasierte RGB-Beleuchtungssteuerung";

    package = lib.mkOption {
      type = lib.types.package;
      default = self.packages.${pkgs.stdenv.hostPlatform.system}.artemis;
      defaultText = lib.literalExpression "artemis-flake.packages.\${system}.artemis";
      description = "Das zu installierende Artemis-Paket.";
    };

    autostart = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Artemis beim Login der grafischen Sitzung minimiert im Tray starten
        (XDG-Autostart, funktioniert mit KDE, GNOME, Hyprland mit xdg-autostart usw.).
      '';
    };

    hidrawAccess = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Udev-Regel, die dem an der Konsole angemeldeten Benutzer (uaccess) Zugriff auf
        alle `/dev/hidraw*`-Geräte gibt. Die meisten Artemis-Geräteplugins sprechen
        Tastaturen, Mäuse und Controller direkt über HID an und brauchen das.
      '';
    };

    inputUsers = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "alice" ];
      description = ''
        Benutzer, die in die Gruppe `input` aufgenommen werden. Artemis liest
        Tastatur- und Mauseingaben aus `/dev/input/event*` (für reaktive Effekte
        und Tastenkürzel). Achtung: Mitglieder von `input` können alle Eingaben
        mitlesen.
      '';
    };

    openrgb = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Zusätzlich den OpenRGB-Server (`services.hardware.openrgb`) aktivieren.
        Artemis kann ihn über das OpenRGB-Plugin aus dem Workshop als
        Geräteanbieter nutzen, das deckt viele Mainboards, RAM und GPUs ab.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];

    # Die Udev-Regel bekommt eine niedrige Nummer, damit sie vor 73-seat-late.rules
    # greift, wo das uaccess-Tag ausgewertet wird.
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
