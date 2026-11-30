{
  source,
  runCommand,
  unzip,
}:
runCommand "kanata-${source.version}"
  {
    nativeBuildInputs = [ unzip ];
    meta = {
      mainProgram = "kanata";
      platforms = [ "aarch64-darwin" ];
    };
  }
  ''
    unzip "${source.src}" kanata_macos_arm64
    install -Dm755 kanata_macos_arm64 "$out/bin/kanata"
    "$out/bin/kanata" --version
  ''
