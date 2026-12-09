{ config, ... }:
{
  programs.ruff = {
    enable = true;
    settings = {
      # cache-dir
      cache-dir = "${config.xdg.cacheHome}/ruff";
      extend-exclude = [ "build" ];
      line-length = 300;
      indent-width = 4;

      lint = {
        select = [ "ALL" ];
        ignore = [
          "COM812"
          "E501"
          "PGH"
          "DJ"
          "D"
          "T20"
          "ERA"
          "C90"
          "FA102"
          "RUF001"
          "PLR0915"
          "S101"
          "S311"
          "S104"
        ];
        fixable = [
          "I"
          "SIM118"
        ];
        unfixable = [ ];
      };

      format = {
        # Like Black, use double quotes for strings.
        quote-style = "double";
        # Like Black, indent with spaces, rather than tabs.
        indent-style = "space";
        # Like Black, respect magic trailing commas.
        skip-magic-trailing-comma = false;
        # Like Black, automatically detect the appropriate line ending.
        line-ending = "auto";
      };
    };
  };
}
