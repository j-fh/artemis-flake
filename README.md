# Artemis RGB – NixOS flake

Builds [Artemis](https://github.com/Artemis-RGB/Artemis) (the Linux UI, `Artemis.UI.Linux`)
from source with `buildDotnetModule` and .NET 10, and ships a NixOS module.

## Try it

```bash
nix run github:j-fh/artemis-flake
nix build github:j-fh/artemis-flake#artemis
```

## Using it in your NixOS configuration

```nix
# your system's flake.nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    artemis = {
      url = "github:j-fh/artemis-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, artemis, ... }: {
    nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        ./configuration.nix
        artemis.nixosModules.default
        {
          programs.artemis = {
            enable = true;
            autostart = true;              # start minimized to the tray on login
            inputUsers = [ "yourname" ];   # read keyboard/mouse input for effects
            # openrgb = true;              # also run the OpenRGB server (motherboard, RAM, GPU)
            # hidrawAccess = true;         # default: /dev/hidraw* access for the logged-in user
          };
        }
      ];
    };
  };
}
```

The module uses the package from this flake, which already has the unfree exception built in.
If you use the overlay instead (`artemis.overlays.default` → `pkgs.artemis`), you have to allow
Artemis yourself, for example:
`nixpkgs.config.allowUnfreePredicate = pkg: lib.getName pkg == "artemis";`

### Options

| Option | Default | Effect |
|---|---|---|
| `enable` | `false` | Installs Artemis (with `.desktop` entry, icons and `artemis://` links) |
| `package` | this flake's package | Use a different package |
| `autostart` | `false` | XDG autostart with `--autorun --minimized` |
| `hidrawAccess` | `true` | udev rule: `/dev/hidraw*` via `uaccess` for the user at the seat |
| `inputUsers` | `[]` | Users added to the `input` group (Artemis reads `/dev/input/event*`) |
| `openrgb` | `false` | Enables `services.hardware.openrgb` |

After first setting `hidrawAccess` or `inputUsers`, log out and back in once.

## Notes

- **License:** Artemis is licensed under the *PolyForm Noncommercial 1.0.0*, which allows
  noncommercial use only. Nix therefore treats it as unfree.
- **Updates:** The built-in updater is turned off (it would write into the read-only Nix store),
  so the app shows "Version local". Plugins and profiles from the workshop work as usual; they
  are stored in `~/.local/share/Artemis`.
- **New Artemis version:** `./pkgs/artemis/update.sh` fetches the latest `master` commit, updates
  rev, hash and version, and regenerates `deps.json` (the NuGet dependencies).
- **Tray icon:** needs a StatusNotifier host (KDE has one; on GNOME use the AppIndicator extension).
- Artemis plugins are loaded as .NET DLLs at runtime. If a plugin needs a native library that is
  missing here, add it to `runtimeDeps` in `pkgs/artemis/package.nix`.
