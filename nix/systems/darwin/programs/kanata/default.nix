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

  runtimeDirectory = "/Library/Application Support/Kanata";
  runtimeBinary = "${runtimeDirectory}/kanata";
  runtimeKeymap = "${runtimeDirectory}/kanata.kbd";
  binaryReloadPending = "${runtimeDirectory}/.binary-reload-pending";
  keymapReloadPending = "${runtimeDirectory}/.keymap-reload-pending";

  driver = sources.kanata-driverkit;
  driverId = "org.pqrs.Karabiner-DriverKit-VirtualHIDDevice";
  driverDaemon = "/Library/Application Support/org.pqrs/Karabiner-DriverKit-VirtualHIDDevice/Applications/Karabiner-VirtualHIDDevice-Daemon.app/Contents/MacOS/Karabiner-VirtualHIDDevice-Daemon";
  driverManager = "/Applications/.Karabiner-VirtualHIDDevice-Manager.app/Contents/MacOS/Karabiner-VirtualHIDDevice-Manager";
  elementsApp = "/Applications/Karabiner-Elements.app";
  driverLabel = "org.pqrs.Karabiner-VirtualHIDDevice-Daemon";
  kanataLabel = "dev.kanata.kanata";
  kanataPlist = "/Library/LaunchDaemons/${kanataLabel}.plist";

in
{
  environment.systemPackages = [ kanata ];

  launchd.daemons = {
    kanata-driverkit.serviceConfig = {
      Label = driverLabel;
      # Use the system shell so this job can start before /nix is mounted.
      ProgramArguments = [
        "/bin/sh"
        "-c"
        ''
          if [ -e ${lib.escapeShellArg elementsApp} ] || [ ! -x ${lib.escapeShellArg driverDaemon} ]; then
            exit 0
          fi
          exec ${lib.escapeShellArg driverDaemon}
        ''
      ];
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
        runtimeBinary
        "--no-wait"
        "--cfg"
        runtimeKeymap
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

  # The system daemon must launch directly for TCC, including before /nix mounts.
  system.activationScripts.extraActivation.text = lib.mkAfter ''
    /usr/bin/install -d -o root -g wheel -m 0755 ${lib.escapeShellArg runtimeDirectory}

    installKanataFile() (
      local staged
      staged=$(/usr/bin/mktemp ${lib.escapeShellArg "${runtimeDirectory}/.kanata.XXXXXXXX"})
      trap '/bin/rm -f "$staged"' EXIT
      /usr/bin/install -o root -g wheel -m "$3" "$1" "$staged"
      /bin/mv -f "$staged" "$2"
    )

    # Record pending reloads before copying so an interrupted switch can retry.
    if [[ ! -x ${lib.escapeShellArg runtimeBinary} ]] ||
       ! /usr/bin/cmp -s ${lib.getExe kanata} ${lib.escapeShellArg runtimeBinary}; then
      /usr/bin/touch ${lib.escapeShellArg binaryReloadPending}
      installKanataFile ${lib.getExe kanata} ${lib.escapeShellArg runtimeBinary} 0755
    fi
    if ! /usr/bin/cmp -s ${keymap} ${lib.escapeShellArg runtimeKeymap}; then
      /usr/bin/touch ${lib.escapeShellArg keymapReloadPending}
      installKanataFile ${keymap} ${lib.escapeShellArg runtimeKeymap} 0644
    fi
  '';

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
      if ! /bin/launchctl print system/${kanataLabel} >/dev/null 2>&1; then
        /bin/launchctl bootstrap system ${lib.escapeShellArg kanataPlist}
      elif [[ -f ${lib.escapeShellArg binaryReloadPending} ]]; then
        # Re-register the job so launchd reads the new executable's code signature.
        /bin/launchctl bootout system/${kanataLabel}
        /bin/launchctl bootstrap system ${lib.escapeShellArg kanataPlist}
      elif [[ -f ${lib.escapeShellArg keymapReloadPending} ]]; then
        /bin/launchctl kickstart -k system/${kanataLabel}
      else
        /bin/launchctl kickstart system/${kanataLabel}
      fi
      /bin/rm -f ${
        lib.escapeShellArgs [
          binaryReloadPending
          keymapReloadPending
        ]
      }
    fi
  '';
}
