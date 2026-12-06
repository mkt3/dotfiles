{ pkgs, name, src }:
pkgs.runCommand name { nativeBuildInputs = [ pkgs.swift ]; } ''
  mkdir -p "$out/bin"
  swiftc -O -module-cache-path "$TMPDIR/swift-cache" ${src} -o "$out/bin/${name}"
''
