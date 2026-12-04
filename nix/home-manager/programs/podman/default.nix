{ ... }:
let
  localRegistry = "localhost:5000";
in
{
  services.podman = {
    enable = true;
    autoUpdate.enable = false;

    settings = {
      policy = {
        default = [ { type = "reject"; } ];
        transports = {
          docker.${localRegistry} = [ { type = "insecureAcceptAnything"; } ];
          "docker-archive"."" = [ { type = "insecureAcceptAnything"; } ];
          "containers-storage"."" = [ { type = "insecureAcceptAnything"; } ];
        };
      };

      registries.registry = [
        {
          location = localRegistry;
          insecure = true;
        }
      ];
    };
  };
}
