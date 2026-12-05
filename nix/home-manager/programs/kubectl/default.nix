{
  config,
  pkgs,
  ...
}:
let
  kubeDir = "${config.xdg.configHome}/kube";
in
{
  home.packages = [ pkgs.kubectl ];

  home.sessionVariables = {
    KUBECONFIG = "${kubeDir}/config";
    KUBECACHEDIR = kubeDir;
  };
}
