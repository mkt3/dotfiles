{ pkgs, ... }:

{
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware = {
    graphics = {
      enable = true;
      extraPackages = with pkgs; [
        nvidia-vaapi-driver
      ];
    };
    nvidia = {
      open = true;
      powerManagement.enable = true;
      nvidiaSettings = true;
      modesetting.enable = true;
    };

    # Keep the LG display identifiable when the KVM temporarily drops EDID.
    display = {
      edid.packages = [
        (pkgs.runCommand "lg-hdr-4k-edid" { } ''
          install -Dm644 ${./lg-hdr-4k.bin} "$out/lib/firmware/edid/lg-hdr-4k.bin"
        '')
      ];
      outputs = {
        "Unknown-1".edid = "lg-hdr-4k.bin";
        "Unknown-2".edid = "lg-hdr-4k.bin";
      };
    };
  };

  environment.variables = {
    LIBVA_DRIVER_NAME = "nvidia";
    __GLX_VENDOR_LIBRARY_NAME = "nvidia";
    NVD_BACKEND = "direct";
  };
}
