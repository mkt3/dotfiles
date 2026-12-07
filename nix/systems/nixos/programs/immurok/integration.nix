{
  runCommand,
  immurok,
  packaging,
}:
runCommand "immurok-system-integration-${immurok.version}" { } ''
  mkdir -p "$out/lib/systemd/"{system,user}
  substitute ${packaging}/immurok-daemon.service "$out/lib/systemd/system/immurok-daemon.service" \
    --replace-fail /usr/bin/immurok-daemon ${immurok}/bin/immurok-daemon
  # default.target starts this agent and must be able to finish its own transaction.
  substitute ${packaging}/immurok-session-agent.service "$out/lib/systemd/user/immurok-session-agent.service" \
    --replace-fail /usr/bin/immurok-session-agent ${immurok}/bin/immurok-session-agent \
    --replace-fail 'After=default.target' ""
  install -Dm644 ${packaging}/dbus/immurok.conf "$out/share/dbus-1/system.d/immurok.conf"
''
