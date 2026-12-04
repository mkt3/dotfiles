let
  lock = builtins.fromJSON (builtins.readFile ./flake.lock);
  nixpkgsNode = lock.nodes.${lock.root}.inputs.nixpkgs;
in
import (builtins.fetchTree lock.nodes.${nixpkgsNode}.locked) {
  config = { };
  overlays = [ ];
}
