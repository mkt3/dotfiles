{
  description = "Nix system flake";

  nixConfig = {
    extra-substituters = [ "https://cache.numtide.com" ];
    extra-trusted-public-keys = [ "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g=" ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    # Zotero 10 requires Firefox ESR 140, removed from unstable in #567873.
    # Remove this pin once nixpkgs fixes Zotero (NixOS/nixpkgs#569006).
    nixpkgs-zotero = {
      url = "github:NixOS/nixpkgs/7a0f122f5090cf4c2ade2a13a0e229d4e19ba71f";
      flake = false;
    };
    emacs-overlay = {
      url = "github:nix-community/emacs-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    llm-agents = {
      url = "github:numtide/llm-agents.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    agent-skills = {
      url = "github:Kyure-A/agent-skills-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    ax = {
      url = "github:yusukebe/ax";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    anthropic-skills = {
      url = "github:anthropics/skills";
      flake = false;
    };
    mattpocock-skills = {
      url = "github:mattpocock/skills";
      flake = false;
    };
    nix-darwin = {
      url = "github:LnL7/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-mac-app-identity = {
      url = "github:natsukium/nix-mac-app-identity";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    xremap = {
      url = "github:xremap/nix-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    lanzaboote = {
      url = "github:nix-community/lanzaboote";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs =
    inputs@{
      nix-darwin,
      nixpkgs,
      home-manager,
      ...
    }:
    let
      host = builtins.fromJSON (builtins.readFile ./host.json);
      inherit (host)
        platform
        os
        hostname
        username
        homeDirectory
        isGUI
        isDev
        ;

      pkgs = import nixpkgs {
        config.allowUnfree = true;
        overlays = [
          inputs.emacs-overlay.overlays.default
          (import ./home-manager/overlays/recoll)
          (_: prev: {
            zotero =
              (import inputs.nixpkgs-zotero {
                system = prev.stdenv.hostPlatform.system;
                config = prev.config;
              }).zotero;
          })
        ];
        system = platform;
      };
      isLinux = pkgs.stdenv.hostPlatform.isLinux;
      isDarwin = pkgs.stdenv.hostPlatform.isDarwin;
      hostProfiles = import ./systems/hosts.nix { inherit (inputs) nixos-hardware; };
      hostProfile = hostProfiles.${hostname} or hostProfiles.default;
      commonSpecialArgs = inputs // {
        inputs = inputs;
        useImmurok = hostProfile.useImmurok or false;
        inherit
          platform
          username
          hostname
          homeDirectory
          isGUI
          isDev
          isLinux
          isDarwin
          ;
      };
    in
    nixpkgs.lib.optionalAttrs (os == "nixos") {
      nixosConfigurations."${hostname}" =
        let
          specialArgs = commonSpecialArgs // {
            os = "nixos";
            isNixOS = true;
          };
        in
        nixpkgs.lib.nixosSystem {
          inherit pkgs;
          specialArgs = specialArgs // {
            nixosHostModules = hostProfile.nixosModules;
          };
          modules = [
            ./systems/common/host-users.nix
            ./systems/nixos/configuration.nix
            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.users."${username}" = import ./home-manager/home.nix;
              home-manager.extraSpecialArgs = specialArgs;
            }
          ];
        };
    }
    // nixpkgs.lib.optionalAttrs (os == "darwin") {
      darwinConfigurations."${hostname}" =
        let
          specialArgs = commonSpecialArgs // {
            os = "darwin";
            isNixOS = false;
          };
        in
        nix-darwin.lib.darwinSystem {
          inherit pkgs specialArgs;
          modules = [
            ./systems/common/host-users.nix
            ./systems/darwin/system.nix
            ./systems/darwin/catalog-packages.nix
            ./systems/darwin/homebrew-apps.nix
            home-manager.darwinModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.users."${username}" = import ./home-manager/home.nix;
              home-manager.extraSpecialArgs = specialArgs;
            }
          ];
        };
    }
    // nixpkgs.lib.optionalAttrs (os == "ubuntu") {
      homeConfigurations."${username}" =
        let
          specialArgs = commonSpecialArgs // {
            os = "ubuntu";
            isNixOS = false;
          };
        in
        home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          extraSpecialArgs = specialArgs;
          modules = [
            { nix.package = pkgs.nix; }
            (import ./home-manager/home.nix)
          ];
        };
    };
}
