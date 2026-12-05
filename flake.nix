{
  description = "Artemis RGB – profilbasierte RGB-Steuerung, als Nix-Paket und NixOS-Modul";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f system);

      # Artemis steht unter der PolyForm-Noncommercial-Lizenz (für Nix "unfree").
      # Nur dieses eine Paket wird freigegeben, sonst bleibt alles wie gehabt.
      pkgsFor =
        system:
        import nixpkgs {
          inherit system;
          config.allowUnfreePredicate = pkg: (nixpkgs.lib.getName pkg) == "artemis";
        };
    in
    {
      packages = forAllSystems (system: rec {
        artemis = (pkgsFor system).callPackage ./pkgs/artemis/package.nix { };
        default = artemis;
      });

      apps = forAllSystems (system: {
        default = {
          type = "app";
          program = nixpkgs.lib.getExe self.packages.${system}.artemis;
        };
      });

      overlays.default = final: prev: {
        artemis = final.callPackage ./pkgs/artemis/package.nix { };
      };

      nixosModules = rec {
        artemis = import ./modules/artemis.nix self;
        default = artemis;
      };

      formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixfmt);
    };
}
