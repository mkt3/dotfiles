{ config, ... }:
let
  resourceThresholds = {
    critical = 90;
    warn = 70;
  };
in
{
  programs.k9s = {
    enable = true;

    aliases = {
      dp = "deployments";
      sec = "v1/secrets";
      jo = "jobs";
      cr = "clusterroles";
      crb = "clusterrolebindings";
      ro = "roles";
      rb = "rolebindings";
      np = "networkpolicies";
    };

    settings = {
      k9s = {
        liveViewAutoRefresh = false;
        gpuVendors = { };
        screenDumpDir = "${config.xdg.stateHome}/k9s/screen-dumps";
        refreshRate = 2;
        apiServerTimeout = "2m0s";
        maxConnRetry = 5;
        readOnly = false;
        noExitOnCtrlC = false;
        portForwardAddress = "localhost";
        ui = {
          enableMouse = false;
          headless = false;
          logoless = false;
          crumbsless = false;
          splashless = false;
          reactive = false;
          noIcons = false;
          defaultsToFullScreen = false;
          useFullGVRTitle = false;
          skin = "nord";
        };

        skipLatestRevCheck = false;
        disablePodCounting = false;
        shellPod = {
          image = "busybox:1.35.0";
          namespace = "default";
          limits = {
            cpu = "100m";
            memory = "100Mi";
          };
        };
        imageScans = {
          enable = false;
          exclusions = {
            namespaces = [ ];
            labels = { };
          };
        };
        logger = {
          tail = 100;
          buffer = 5000;
          sinceSeconds = -1;
          textWrap = false;
          disableAutoscroll = false;
          showTime = false;
        };
        thresholds = {
          cpu = resourceThresholds;
          memory = resourceThresholds;
        };
        defaultView = "pods";
      };
    };

    skins.nord.k9s = import ./skin.nix;
  };
}
