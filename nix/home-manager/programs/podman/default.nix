{ ... }:
let
  localRegistry = "localhost:5000";
  acceptUnsigned = [ { type = "insecureAcceptAnything"; } ];
in
{
  services.podman = {
    enable = true;
    autoUpdate.enable = false;

    settings = {
      policy = {
        default = [ { type = "reject"; } ];
        transports = {
          docker.${localRegistry} = acceptUnsigned;
          "docker-archive"."" = acceptUnsigned;
          "containers-storage"."" = acceptUnsigned;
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
