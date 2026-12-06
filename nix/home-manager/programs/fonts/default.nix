{
  cjkSansFont,
  pkgs,
  lib,
  isLinux,
  ...
}:
let
  emojiFont = "Noto Color Emoji";
in
{
  fonts.fontconfig = {
    enable = true;
    defaultFonts = lib.optionalAttrs isLinux {
      serif = [
        "Noto Serif"
        emojiFont
      ];
      sansSerif = [
        cjkSansFont
        "Noto Sans"
        emojiFont
      ];
      monospace = [
        "Noto Sans Mono"
        emojiFont
      ];
      emoji = [ emojiFont ];
    };
  };

  home.packages = with pkgs; [
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-cjk-serif
    noto-fonts-color-emoji
    nerd-fonts.hack
    plemoljp-nf
    migu
  ];
}
