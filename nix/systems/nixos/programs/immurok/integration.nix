{
  runCommand,
  immurok,
  packaging,
}:
runCommand "immurok-system-integration-${immurok.version}" { } ''
  mkdir -p "$out/lib/systemd/"{system,user}
  install_unit() {
    local name=$1 scope=$2
    shift 2
    substitute "${packaging}/$name.service" "$out/lib/systemd/$scope/$name.service" \
      --replace-fail "/usr/bin/$name" "${immurok}/bin/$name" "$@"
  }

  install_unit immurok-daemon system
  # default.target starts this agent and must be able to finish its own transaction.
  install_unit immurok-session-agent user \
    --replace-fail 'After=default.target' ""
  install -Dm644 ${packaging}/dbus/immurok.conf "$out/share/dbus-1/system.d/immurok.conf"
''
