{
  description = "Example Darwin system flake";

  inputs = {
    # Work (aarch64-darwin): track the latest release.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Personal (x86_64-darwin): frozen, since newer nixpkgs dropped Intel Macs.
    nixpkgs-personal.url = "github:NixOS/nixpkgs/nixos-25.05";
    nixpkgs-personal-26-05.url = "github:NixOS/nixpkgs/nixos-26.05";
    nix-darwin-personal = {
      url = "github:LnL7/nix-darwin/nix-darwin-25.05";
      inputs.nixpkgs.follows = "nixpkgs-personal";
    };
    home-manager-personal = {
      url = "github:nix-community/home-manager/release-25.05";
      inputs.nixpkgs.follows = "nixpkgs-personal";
    };
    # sbcl is broken on x86_64-darwin in the nixpkgs mac-app-util pins.
    mac-app-util-personal = {
      url = "github:hraban/mac-app-util";
      inputs.nixpkgs.follows = "nixpkgs-personal";
    };

    flake-utils.url = "github:numtide/flake-utils";
    # Don't make mac-app-util follow our flake-utils: its own `systems` input
    # (nix-systems/default-darwin) is what includes x86_64-darwin.
    mac-app-util.url = "github:hraban/mac-app-util";
  };

  outputs = inputs @ {
    self,
    nixpkgs,
    nixpkgs-unstable,
    home-manager,
    nixpkgs-personal,
    nixpkgs-personal-26-05,
    nix-darwin-personal,
    home-manager-personal,
    mac-app-util-personal,
    mac-app-util,
    flake-utils,
  }: let
    opts = {
      personal = rec {
        system = "x86_64-darwin";
        username = "mattjbray";
        homeDirectory = "/Users/${username}";
        github.user = "mattjbray";
        # Flake input used by the `nr`/`ns` shell helpers.
        nixpkgsInput = "nixpkgs-personal";
        nixpkgs = nixpkgs-personal;
        home-manager = home-manager-personal;
        mac-app-util = mac-app-util-personal;
        homeModule = ./home-personal.nix;
        # Newer packages backported from 26.05 (the last release supporting x86_64-darwin).
        overlays = [
          (final: prev: let
            pkgs-26-05 = import nixpkgs-personal-26-05 {inherit (prev) system;};
          in {
            inherit (pkgs-26-05) awscli2 gh jira-cli-go;
          })
        ];
        nixDarwinHomeManager = false;
        configuration = {
          ids.gids.nixbld = 350;
        };
      };
      work = rec {
        system = "aarch64-darwin";
        username = "mattjbray";
        homeDirectory = "/Users/${username}";
        github.user = "gn-matt-b";
        nixpkgsInput = "nixpkgs";
        inherit nixpkgs home-manager mac-app-util;
        homeModule = ./home-work.nix;
        overlays = [];
        nixDarwinHomeManager = false;
      };
    };

    mkPkgs = opts:
      import opts.nixpkgs {
        inherit (opts) system overlays;
        config.allowUnfree = true;
      };

    mkDarwinConfiguration = opts: let
      system = opts.system;
    in
      nix-darwin-personal.lib.darwinSystem {
        modules =
          [
            opts.mac-app-util.darwinModules.default
            ./configuration.nix
            {nixpkgs.overlays = opts.overlays;}
          ]
          ++ (
            if opts.nixDarwinHomeManager
            then [
              opts.home-manager.darwinModules.default
            ]
            else []
          );
        specialArgs = {inherit inputs self system opts;};
      };

    mkHomeConfiguration = opts: let
      system = opts.system;
      pkgs-unstable = import nixpkgs-unstable {inherit system;};
    in
      opts.home-manager.lib.homeManagerConfiguration {
        pkgs = mkPkgs opts;
        modules = [
          opts.mac-app-util.homeManagerModules.default
          ./home.nix
          opts.homeModule
        ];
        extraSpecialArgs = {
          inherit pkgs-unstable opts;
        };
      };
    configs = {
      # Build darwin flake using:
      # $ darwin-rebuild build --flake .#personal
      darwinConfigurations.personal = mkDarwinConfiguration opts.personal;

      # Expose the package set, including overlays, for convenience.
      darwinPackages = self.darwinConfigurations.personal.pkgs;

      # Build home-manager config using:
      # $ home-manager build --flake .#work
      homeConfigurations.work = mkHomeConfiguration opts.work;
      homeConfigurations.personal = mkHomeConfiguration opts.personal;
    };
  in
    configs
    // flake-utils.lib.eachSystem ["aarch64-darwin" "x86_64-darwin"] (
      system: let
        pkgs = import (
          if system == "x86_64-darwin"
          then nixpkgs-personal
          else nixpkgs
        ) {inherit system;};
      in {
        formatter = pkgs.alejandra;
      }
    );
}
