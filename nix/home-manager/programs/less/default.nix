{ ... }:
{
  programs.less = {
    enable = true;
    options = [
      "-g"
      "-i"
      "-M"
      "-R"
      "-S"
      "-W"
      "-x4"
    ];
  };
}
