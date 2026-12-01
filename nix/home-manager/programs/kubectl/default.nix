{
  config,
  pkgs,
  ...
}:
{
  home.packages = [ pkgs.kubectl ];

  home.sessionVariables = {
    KUBECONFIG = "${config.xdg.configHome}/kube/config";
    KUBECACHEDIR = "${config.xdg.configHome}/kube";
  };
}
