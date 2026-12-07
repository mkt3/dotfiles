final: prev:
let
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
    let
      removeRequiredFragment =
        phase: fragment:
        let
          value = old.${phase} or "";
        in
        if prev.lib.hasInfix fragment value then
          prev.lib.replaceStrings [ fragment ] [ "" ] value
        else
          throw "recoll overlay: expected Darwin fragment was not found in ${phase}; review the nixpkgs Recoll definition";
    in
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
      postInstall = removeRequiredFragment "postInstall" darwinAppInstall;
      postFixup = removeRequiredFragment "postFixup" darwinAppSymlink;
      meta = (old.meta or { }) // {
        broken = false;
      };
    }
  );
}
