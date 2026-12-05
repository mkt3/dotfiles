{ pkgs, lib, ... }:

let
  sevenZip = lib.getExe pkgs._7zz;
  wzip = pkgs.writeShellApplication {
    name = "wzip";
    text = ''
      if [ "$#" -lt 2 ]; then
        echo "Usage: wzip <output_zip_name.zip> <file_or_dir> [...]"
        exit 1
      fi

      OUT="$1"
      shift

      '${sevenZip}' a -tzip -mx=9 -mcu '-xr!*.DS_Store' '-xr!__MACOSX' -- "$OUT" "$@"

      echo "Created ZIP: $OUT"
    '';
  };
in
{
  home.packages = [ wzip ];
}
