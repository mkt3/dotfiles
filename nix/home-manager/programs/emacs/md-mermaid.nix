{ pkgs, isDarwin }:
let
  src = pkgs.fetchFromGitHub {
    owner = "ahmetus";
    repo = "md-mermaid";
    rev = "e9c8b6a4393dcc28f5796d9cf6d69d7ff05198f2";
    hash = "sha256-opiXy+w92NmWd5C0bFe7nxuagmxxRJIf+Luo63HJFf8=";
  };
  chromium = pkgs.stdenvNoCC.mkDerivation rec {
    pname = "ungoogled-chromium";
    version = "157.0.8103.78-1.1";
    src = pkgs.fetchurl {
      url = "https://github.com/ungoogled-software/ungoogled-chromium-macos/releases/download/${version}/ungoogled-chromium_${version}_arm64-macos.dmg";
      sha256 = "bdfe0ee51e47b7ff49c94778c6d9adb08a626dfbd6089570bbbb455410f1a41a";
    };
    nativeBuildInputs = [ pkgs.undmg ];
    sourceRoot = ".";
    dontFixup = true;
    installPhase = ''
      mkdir -p "$out/Applications"
      cp -R Chromium.app "$out/Applications/"
    '';
    meta.platforms = [ "aarch64-darwin" ];
  };
  cli = pkgs.mermaid-cli;
in
pkgs.runCommand "md-mermaid-live" { } ''
  mkdir -p "$out/scripts"
  cp ${src}/md-mermaid*.el "$out/"
  cp ${src}/scripts/{md-mermaid.sh,md_mermaid_snippet.py,friendly_errors.py} "$out/scripts/"
  # Mermaid CLI 12 replaced its --width option with --size.
  substituteInPlace "$out/scripts/md_mermaid_snippet.py" \
    --replace-fail '"mmdc"' '"${pkgs.lib.getExe cli}"' \
    --replace-fail 'cmd += ["--width", str(width)]' 'cmd += ["--size", str(width)]'
  ${pkgs.lib.optionalString isDarwin ''
    # The upstream live extension looks for this filename for Puppeteer options.
    echo '${
      builtins.toJSON {
        executablePath = "${chromium}/Applications/Chromium.app/Contents/MacOS/Chromium";
      }
    }' \
      > "$out/puppeteer-no-sandbox.json"
  ''}
''
