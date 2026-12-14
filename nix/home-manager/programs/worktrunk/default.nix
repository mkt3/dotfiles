{ ... }:
{
  programs.worktrunk = {
    enable = true;
    enableZshIntegration = true;

    settings = {
      pre-start.copy = "wt step copy-ignored";
    };
  };
}
