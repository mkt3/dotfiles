{
  platform = builtins.getEnv "HOST_CONFIG_PLATFORM";
  os = builtins.getEnv "HOST_CONFIG_OS";
  hostname = builtins.getEnv "HOST_CONFIG_HOSTNAME";
  username = builtins.getEnv "HOST_CONFIG_USERNAME";
  homeDirectory = builtins.getEnv "HOST_CONFIG_HOME";
  isGUI = builtins.getEnv "HOST_CONFIG_IS_GUI" == "y";
  isDev = builtins.getEnv "HOST_CONFIG_IS_DEV" == "y";
}
