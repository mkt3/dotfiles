{ lib, pkgs, ... }:
let
  sources = pkgs.callPackage ../../../../_sources/generated.nix { };
  kanata = pkgs.callPackage ./package.nix { source = sources.kanata; };
  keymap = pkgs.runCommand "kanata.kbd" { } ''
    ${lib.getExe kanata} --check --cfg ${./kanata.kbd}
    cp ${./kanata.kbd} "$out"
  '';
  contextAgent = pkgs.runCommand "kanata-context" { nativeBuildInputs = [ pkgs.swift ]; } ''
    mkdir -p "$out/bin"
    swiftc -O -module-cache-path "$TMPDIR/swift-cache" ${./context.swift} -o "$out/bin/kanata-context"
  '';
  contextAddress = "127.0.0.1";
  contextPort = "5829";

  driver = sources.kanata-driverkit;
  driverId = "org.pqrs.Karabiner-DriverKit-VirtualHIDDevice";
  driverDaemon = "/Library/Application Support/org.pqrs/Karabiner-DriverKit-VirtualHIDDevice/Applications/Karabiner-VirtualHIDDevice-Daemon.app/Contents/MacOS/Karabiner-VirtualHIDDevice-Daemon";
  driverManager = "/Applications/.Karabiner-VirtualHIDDevice-Manager.app/Contents/MacOS/Karabiner-VirtualHIDDevice-Manager";
  elementsApp = "/Applications/Karabiner-Elements.app";
  driverLabel = "org.pqrs.Karabiner-VirtualHIDDevice-Daemon";
  kanataLabel = "dev.kanata.kanata";

  # nix-darwin loads launchd jobs before Homebrew removes obsolete casks.
  startDriver = pkgs.writeShellScript "start-kanata-driver" ''
    if [[ -e ${lib.escapeShellArg elementsApp} || ! -x ${lib.escapeShellArg driverDaemon} ]]; then
      exit 0
    fi
    exec ${lib.escapeShellArg driverDaemon}
  '';
in
{
  environment.systemPackages = [ kanata ];

  launchd.daemons = {
    kanata-driverkit.serviceConfig = {
      Label = driverLabel;
      ProgramArguments = [ "${startDriver}" ];
      ProcessType = "Interactive";
      RunAtLoad = true;
      KeepAlive.SuccessfulExit = false;
      ThrottleInterval = 10;
      StandardErrorPath = "/var/log/kanata-driverkit.log";
      StandardOutPath = "/var/log/kanata-driverkit.log";
    };
    kanata.serviceConfig = {
      Label = kanataLabel;
      # macOS attributes privacy permissions to the executable launchd starts.
      ProgramArguments = [
        (lib.getExe kanata)
        "--no-wait"
        "--cfg"
        "${keymap}"
        "--port"
        "${contextAddress}:${contextPort}"
      ];
      ProcessType = "Interactive";
      KeepAlive.PathState.${elementsApp} = false;
      ThrottleInterval = 10;
      StandardErrorPath = "/var/log/kanata.log";
      StandardOutPath = "/var/log/kanata.log";
    };
  };

  launchd.user.agents.kanata-context.serviceConfig = {
    Label = "dev.kanata.context";
    ProgramArguments = [
      "${contextAgent}/bin/kanata-context"
      contextAddress
      contextPort
    ];
    RunAtLoad = true;
    KeepAlive = true;
    ThrottleInterval = 10;
  };

  system.activationScripts.postActivation.text = lib.mkAfter ''
    if [[ -e ${lib.escapeShellArg elementsApp} ]]; then
      printf '%s\n' 'Karabiner-Elements is still installed. Uninstall its cask and rerun make apply to start Kanata.' >&2
    else
      installedKanataDriver=$(
        /usr/sbin/pkgutil --pkg-info-plist ${driverId} 2>/dev/null |
          /usr/bin/plutil -extract pkg-version raw - 2>/dev/null
      ) || installedKanataDriver=

      if [[ "$installedKanataDriver" != ${driver.version} ||
            ! -x ${lib.escapeShellArg driverDaemon} ||
            ! -x ${lib.escapeShellArg driverManager} ]]; then
        echo "Installing Karabiner DriverKit ${driver.version} for Kanata..."
        /usr/sbin/installer -pkg ${driver.src} -target /

        if ! ${lib.escapeShellArg driverManager} forceActivate; then
          printf '%s\n' 'Use Karabiner-VirtualHIDDevice-Manager to activate DriverKit after allowing its extension in System Settings.' >&2
        fi
        /bin/launchctl kickstart -k system/${driverLabel}
      else
        /bin/launchctl kickstart system/${driverLabel}
      fi
      /bin/launchctl kickstart system/${kanataLabel}
    fi
  '';
}
