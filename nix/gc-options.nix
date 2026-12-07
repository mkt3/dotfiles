let
  common = {
    automatic = true;
    options = "--delete-older-than 7d";
  };
in
{
  linux = common // { dates = "daily"; };
  darwin = common // {
    interval = {
      Hour = 12;
      Minute = 30;
    };
  };
}
