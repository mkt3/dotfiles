final: prev:
let
  removeRequiredFragment =
    phase: fragment: value:
    if prev.lib.hasInfix fragment value then
      prev.lib.replaceStrings [ fragment ] [ "" ] value
    else
      throw "recoll overlay: expected Darwin fragment was not found in ${phase}; review the nixpkgs Recoll definition";

  darwinAppInstall = ''
    mkdir $out/Applications
    mv $out/bin/recoll.app $out/Applications
  '';

  darwinAppSymlink = ''
    ln -s ../Applications/recoll.app/Contents/MacOS/recoll $out/bin/recoll
  '';
in
{
  recoll = prev.recoll.overrideAttrs (
    old:
    {
      qtWrapperArgs = old.qtWrapperArgs ++ [
        "--prefix"
        "PYTHONPATH"
        ":"
        "${placeholder "out"}/${final.python3.sitePackages}"
      ];
    }
    // prev.lib.optionalAttrs prev.stdenv.hostPlatform.isDarwin {
      mesonFlags = (old.mesonFlags or [ ]) ++ [ "-Dx11mon=false" ];
      NIX_LDFLAGS = (old.NIX_LDFLAGS or "") + " -framework IOKit";
      postInstall = removeRequiredFragment "postInstall" darwinAppInstall (old.postInstall or "");
      postFixup = removeRequiredFragment "postFixup" darwinAppSymlink (old.postFixup or "");
      meta = (old.meta or { }) // {
        broken = false;
      };
    }
  );
}
