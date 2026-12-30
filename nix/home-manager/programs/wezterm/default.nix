{
  config,
  pkgs,
  lib,
  isDarwin,
  monospaceFont,
  ...
}:
let
  toLua = lib.generators.toLua { };
  tmux = config.programs.tmux.package;
  tmuxCommand = if tmux == null then null else lib.getExe' tmux "tmux";
  notifySend = if isDarwin then null else lib.getExe' pkgs.libnotify "notify-send";
  openRepo = pkgs.writeShellApplication {
    name = "wezterm-ghq";
    runtimeInputs = [ pkgs.jq ] ++ lib.optional (!isDarwin) pkgs.openssh;
    text = builtins.readFile ./ghq.sh;
  };
  sshPicker = pkgs.writeShellApplication {
    name = "wezterm-ssh-picker";
    runtimeEnv.SSH_EXTRA_CONFIG_FILE = config.lib.sshConfig.extraConfigFile;
    runtimeInputs = [
      config.lib.sshConfig.hostsPackage
      config.programs.fzf.package
    ] ++ lib.optional (!isDarwin) pkgs.openssh;
    text = builtins.readFile ../fzf/exit-code.sh + builtins.readFile ./ssh.sh;
  };
  settings = {
    font = lib.generators.mkLuaInline ''
      wezterm.font_with_fallback {
        { family = ${toLua monospaceFont}, assume_emoji_presentation = false },
        { family = 'Symbols Nerd Font Mono', assume_emoji_presentation = false },
        { family = 'Noto Color Emoji', assume_emoji_presentation = true },
      }
    '';
    webgpu_power_preference = "HighPerformance";
    use_ime = true;
    macos_forward_to_ime_modifier_mask = "SHIFT|CTRL";
    font_size = if isDarwin then 16.0 else 14.0;
    color_scheme = "nord";
    allow_square_glyphs_to_overflow_width = "Always";
    adjust_window_size_when_changing_font_size = false;
    warn_about_missing_glyphs = true;
    window_padding = {
      left = "0.5cell";
      right = "0.5cell";
      top = 0;
      bottom = 0;
    };
    enable_wayland = true;
    window_close_confirmation = "NeverPrompt";
    check_for_updates = false;
  };
in
{
  home.packages = [ openRepo ] ++ lib.optionals (!isDarwin) [ pkgs.libnotify ];

  programs.wezterm = {
    enable = true;
    package = if isDarwin then config.lib.appIdentity.stabilizeApp pkgs.wezterm else pkgs.wezterm;
    inherit settings;
    extraConfig = ''
      local notify_send = ${toLua notifySend}
      local tmux = ${toLua tmuxCommand}
      local ssh_picker = ${toLua (lib.getExe sshPicker)}
      ${builtins.readFile ./extra.lua}
    '';
  };
}
