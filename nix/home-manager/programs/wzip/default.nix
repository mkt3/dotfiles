{ pkgs, lib, ... }:

let
  sevenZip = lib.getExe pkgs._7zz;
  wzip = pkgs.writeShellApplication {
    name = "wzip";
    runtimeInputs = [ pkgs.coreutils ];
    text = ''
      if [ "$#" -lt 2 ]; then
        echo "Usage: wzip <output_zip_name.zip> <file_or_dir> [...]"
        exit 1
      fi

      out=$1
      shift
      name=$(basename -- "$out")
      if [[ $name != *.* ]]; then out+=.zip; fi
      dest_dir=$(dirname -- "$out")
      mkdir -p -- "$dest_dir"
      stage=$(mktemp -d -- "$dest_dir/.wzip.XXXXXXXX")
      trap 'rm -rf -- "$stage"' EXIT

      excludes=('-xr!*.DS_Store' '-xr!__MACOSX' "-xr!''${stage##*/}")
      inputs=()
      for input in "$@"; do
        if [[ -e $out && $input -ef $out ]]; then continue; fi
        if [[ -e $out && -d $input ]]; then
          relative=$(realpath --relative-to="$input" -- "$out")
          if [[ $relative != .. && $relative != ../* ]]; then
            # 7-Zip strips the parent of absolute paths and paths containing "." or "..".
            prefix=''${input%/}
            case "/$prefix/" in
              *'/./'*|*'/../'*|//*)
                prefix=''${prefix##*/}
                [[ $prefix != . && $prefix != .. ]] || prefix=""
                ;;
            esac
            excludes+=("-x!''${prefix:+$prefix/}$relative")
          fi
        fi
        inputs+=("$input")
      done
      if (( ''${#inputs[@]} == 0 )); then
        echo "No inputs other than the output archive." >&2
        exit 1
      fi
      '${sevenZip}' a -tzip -mx=9 -mcu "''${excludes[@]}" -- "$stage/new.zip" "''${inputs[@]}"
      mv -fT -- "$stage/new.zip" "$out"
      echo "Created ZIP: $out"
    '';
  };
in
{
  home.packages = [ wzip ];
}
