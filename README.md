# Artemis RGB – NixOS-Flake

Baut [Artemis](https://github.com/Artemis-RGB/Artemis) (die Linux-Oberfläche `Artemis.UI.Linux`)
aus dem Quellcode mit `buildDotnetModule` und .NET 10 und bringt ein NixOS-Modul mit.

## Ausprobieren

```bash
nix run path:.        # oder: nix run github:<dein-user>/<repo>, wenn du die Flake hochlädst
nix build .#artemis
```

## In der NixOS-Konfiguration

```nix
# flake.nix deines Systems
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    artemis = {
      url = "path:/etc/nixos/artemis-flake";   # oder github:…
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, artemis, ... }: {
    nixosConfigurations.meinrechner = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        ./configuration.nix
        artemis.nixosModules.default
        {
          programs.artemis = {
            enable = true;
            autostart = true;              # beim Login minimiert im Tray starten
            inputUsers = [ "deinname" ];   # Tastatur-/Mauseingaben für Effekte lesen
            # openrgb = true;              # OpenRGB-Server dazu (Mainboard, RAM, GPU)
            # hidrawAccess = true;         # Standard: Zugriff auf /dev/hidraw* für den angemeldeten Benutzer
          };
        }
      ];
    };
  };
}
```

Das Modul nimmt das Paket aus dieser Flake; die Unfree-Freigabe dafür ist schon eingebaut.
Wer stattdessen das Overlay (`artemis.overlays.default` → `pkgs.artemis`) nutzt, muss Artemis
selbst freigeben, z. B.
`nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "artemis";`

### Optionen

| Option | Standard | Wirkung |
|---|---|---|
| `enable` | `false` | Installiert Artemis (inkl. `.desktop`-Eintrag, Icons, `artemis://`-Links) |
| `package` | Paket der Flake | Anderes Paket verwenden |
| `autostart` | `false` | XDG-Autostart mit `--autorun --minimized` |
| `hidrawAccess` | `true` | Udev-Regel: `/dev/hidraw*` per `uaccess` für den Konsolenbenutzer |
| `inputUsers` | `[]` | Benutzer in die Gruppe `input` (Artemis liest `/dev/input/event*`) |
| `openrgb` | `false` | Aktiviert `services.hardware.openrgb` |

Nach dem ersten Setzen von `hidrawAccess`/`inputUsers` einmal ab- und wieder anmelden.

## Hinweise

- **Lizenz:** Artemis steht unter der *PolyForm Noncommercial 1.0.0* – nur nicht-kommerzielle
  Nutzung. Für Nix ist es daher „unfree“.
- **Updates:** Der eingebaute Updater ist abgeschaltet (er würde in den schreibgeschützten
  Nix-Store schreiben); in der App steht deshalb „Version local“. Plugins und Profile aus dem
  Workshop funktionieren normal, sie landen in `~/.local/share/Artemis`.
- **Neue Artemis-Version:** `./pkgs/artemis/update.sh` holt den neuesten `master`-Commit,
  passt Rev/Hash/Version an und erzeugt `deps.json` (NuGet-Abhängigkeiten) neu.
- **Tray-Icon:** braucht einen StatusNotifier-Host (KDE hat einen, unter GNOME die Erweiterung
  „AppIndicator“).
- Artemis-Plugins werden zur Laufzeit als .NET-DLLs geladen. Braucht ein Plugin eine native
  Bibliothek, die hier fehlt, kann man sie in `runtimeDeps` in `pkgs/artemis/package.nix` ergänzen.
