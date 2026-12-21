{
  description = "Amir CLI Packages";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # hugo pinned to 0.148.2 to match the site's deploy HUGO_VERSION
    nixpkgs-hugo.url = "github:NixOS/nixpkgs/648f70160c03151bc2121d179291337ad6bc564b";
    # tuios on its own nixpkgs so it can be bumped alone: nix flake update nixpkgs-tuios
    nixpkgs-tuios.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    # lazygit can be bumped alone: nix flake update nixpkgs-lazygit
    nixpkgs-lazygit.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  outputs = { nixpkgs, nix-darwin, nixpkgs-hugo, nixpkgs-tuios, nixpkgs-lazygit, ... }:
    let
      systems = [ "aarch64-darwin" "x86_64-darwin" "x86_64-linux" "aarch64-linux" ];
      forAllSystems = nixpkgs.lib.genAttrs systems;

      # unfree packages allowed by name
      allowUnfreePredicate = pkg: builtins.elem (nixpkgs.lib.getName pkg) [
        "keka"
        "mos"
        "rtk"
      ];

      hugoOverlay = final: prev: {
        hugo = nixpkgs-hugo.legacyPackages.${prev.stdenv.hostPlatform.system}.hugo;
      };

      tuiosOverlay = final: prev: {
        tuios = nixpkgs-tuios.legacyPackages.${prev.stdenv.hostPlatform.system}.tuios;
      };

      lazygitOverlay = final: prev: {
        lazygit = nixpkgs-lazygit.legacyPackages.${prev.stdenv.hostPlatform.system}.lazygit;
      };

      overlays = [ hugoOverlay tuiosOverlay lazygitOverlay ];
    in
    {
      # Linux (and any machine without nix-darwin): ./apply.sh builds this into ~/.local/share/nix-tools
      packages = forAllSystems (system:
        let
          pkgs = import nixpkgs {
            inherit system overlays;
            config.allowUnfreePredicate = allowUnfreePredicate;
          };
        in
        {
          default = pkgs.buildEnv {
            name = "my-packages";
            paths = import ./packages.nix pkgs;
          };
        });

      # macOS: ./apply.sh selects the configuration matching LocalHostName.
      # Both Macs intentionally share the same configuration.
      darwinConfigurations = {
        AmirMac = nix-darwin.lib.darwinSystem {
          modules = [
            ./darwin.nix
            {
              nixpkgs.config.allowUnfreePredicate = allowUnfreePredicate;
              nixpkgs.overlays = overlays;
            }
          ];
        };

        "Amir-Macbook-Air-2" = nix-darwin.lib.darwinSystem {
          modules = [
            ./darwin.nix
            {
              nixpkgs.config.allowUnfreePredicate = allowUnfreePredicate;
              nixpkgs.overlays = overlays;
            }
          ];
        };
      };
    };
}
