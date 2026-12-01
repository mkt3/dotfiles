{
  config,
  pkgs,
  ...
}:
{
  home.packages = [ pkgs.dvdplusrwtools ];

  home.sessionVariables.DVDCSS_CACHE = "${config.xdg.dataHome}/dvdcss";
}
