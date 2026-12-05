{ luciole, ... }:
{
  imports = [ luciole.nixosModules.default ];

  programs.luciole.enable = true;
}
