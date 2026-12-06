{
  description = "Artemis RGB – profile-based RGB lighting control, as a Nix package and NixOS module";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f system);

      # Artemis is licensed under the PolyForm Noncommercial license ("unfree" to Nix).
      # Only this one package is allowed; everything else stays as it is.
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
