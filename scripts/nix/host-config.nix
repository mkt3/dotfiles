let
  hostEnv = name: builtins.getEnv "HOST_CONFIG_${name}";
in
{
  platform = hostEnv "PLATFORM";
  os = hostEnv "OS";
  hostname = hostEnv "HOSTNAME";
  username = hostEnv "USERNAME";
  homeDirectory = hostEnv "HOME";
  dotfilesDir = hostEnv "DOTFILES_DIR";
  isGUI = hostEnv "IS_GUI" == "y";
  isDev = hostEnv "IS_DEV" == "y";
}
