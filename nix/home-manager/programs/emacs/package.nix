{
  pkgs,
  isDarwin,
  isGUI,
}:

if isDarwin then
  let
    patchBaseUrl = "https://raw.githubusercontent.com/d12frosted/homebrew-emacs-plus/master/patches/emacs-31";
    fetchEmacsPatch =
      filename: sha256:
      pkgs.fetchpatch {
        url = "${patchBaseUrl}/${filename}";
        inherit sha256;
      };
  in
  pkgs.emacs31.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [
      # Fix limited x-colors when NS Emacs is dumped in a headless environment
      (fetchEmacsPatch "fix-ns-x-colors.patch" "oe3DFgEXwp0cZJl+ufWqTonaeWSliikTRsVDNbcy4Yw=")
      # Make Emacs aware of OS-level light/dark mode
      (fetchEmacsPatch "system-appearance.patch" "4+2U+4+2tpuaThNJfZOjy1JPnneGcsoge9r+WpgNDko=")
      # Enable rounded window with no decoration
      (fetchEmacsPatch "round-undecorated-frame.patch" "KCMEvJzN1OkwFYoMLpZghvdeoO1Ckcxk3Mo19YAf850=")
      # Fix crashes when scrolling on macOS
      (fetchEmacsPatch "fix-ns-scroll-crash.patch" "syC9un5Vy1+bmBWIc+TEwTCM/nfPIxd4IhWYdEfP4qE=")
    ];
  })
else if isGUI then
  pkgs.emacs31-pgtk
else
  pkgs.emacs31-nox
