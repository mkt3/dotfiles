{ pkgs, isDarwin }:
let
  src = pkgs.fetchFromGitHub {
    owner = "ahmetus";
    repo = "md-mermaid";
    rev = "e9c8b6a4393dcc28f5796d9cf6d69d7ff05198f2";
    hash = "sha256-opiXy+w92NmWd5C0bFe7nxuagmxxRJIf+Luo63HJFf8=";
  };
  # On Linux the nixpkgs CLI wrapper sets Puppeteer's executable path.
  cli = if isDarwin then pkgs.mermaid-cli else pkgs.mermaid-cli.override { chromium = pkgs.vivaldi; };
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
        executablePath = "/Applications/Vivaldi.app/Contents/MacOS/Vivaldi";
      }
    }' \
      > "$out/puppeteer-no-sandbox.json"
  ''}
''
