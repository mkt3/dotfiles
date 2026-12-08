{
  description = "Nix system flake";

  nixConfig = {
    extra-substituters = [ "https://cache.numtide.com" ];
    extra-trusted-public-keys = [ "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g=" ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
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
    luciole = {
      url = "github:noctalia-dev/luciole";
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
        ;

      pkgs = import nixpkgs {
        config = {
          allowUnfree = true;
          # Zotero 10 uses the end-of-life Firefox ESR 140 runtime (nixpkgs#572466).
          permittedInsecurePackages = [ "firefox-esr-140-bin-unwrapped-140.17.0esr" ];
        };
        overlays = [
          inputs.emacs-overlay.overlays.default
          (import ./home-manager/overlays/recoll)
        ];
        system = platform;
      };
      hostProfiles = import ./systems/hosts.nix { inherit (inputs) nixos-hardware; };
      hostProfile = hostProfiles.${hostname} or hostProfiles.default;
      specialArgs = inputs // {
        isNixOS = os == "nixos";
        dotfilesDir = host.dotfilesDir or "${host.homeDirectory}/workspace/ghq/github.com/mkt3/dotfiles";
        inherit inputs;
        inherit (pkgs.stdenv.hostPlatform) isLinux isDarwin;
        inherit (host)
          os
          platform
          username
          hostname
          homeDirectory
          isGUI
          isDev
          ;
      };
      homeManagerModule.home-manager = {
        useGlobalPkgs = true;
        useUserPackages = true;
        users."${username}" = import ./home-manager/home.nix;
        extraSpecialArgs = specialArgs;
      };
    in
    nixpkgs.lib.optionalAttrs (os == "nixos") {
      nixosConfigurations."${hostname}" = nixpkgs.lib.nixosSystem {
        inherit pkgs;
        specialArgs = specialArgs // {
          useImmurok = hostProfile.useImmurok or false;
        };
        modules = [
          ./systems/common/host-users.nix
          ./systems/nixos/configuration.nix
          home-manager.nixosModules.home-manager
          homeManagerModule
        ] ++ hostProfile.nixosModules;
      };
    }
    // nixpkgs.lib.optionalAttrs (os == "darwin") {
      darwinConfigurations."${hostname}" = nix-darwin.lib.darwinSystem {
        inherit pkgs specialArgs;
        modules = [
          ./systems/common/host-users.nix
          ./systems/darwin/system.nix
          ./systems/darwin/catalog-packages.nix
          ./systems/darwin/homebrew-apps.nix
          home-manager.darwinModules.home-manager
          homeManagerModule
        ];
      };
    }
    // nixpkgs.lib.optionalAttrs (os == "ubuntu") {
      homeConfigurations."${username}" = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        extraSpecialArgs = specialArgs;
        modules = [
          { nix.package = pkgs.nix; }
          (import ./home-manager/home.nix)
        ];
      };
    };
}
