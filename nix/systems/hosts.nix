{ nixos-hardware }:
{
  default.nixosModules = [ ./nixos/defaultboot.nix ];

  personal-lt.nixosModules = [
    ./nixos/lanzaboote.nix
    ./nixos/personal-lt.nix
    nixos-hardware.nixosModules.lenovo-yoga-7-slim-gen8
  ];

  personal-dt = {
    nixosModules = [
      ./nixos/nvidia.nix
      ./nixos/defaultboot.nix
    ];
    useImmurok = true;
  };
}
