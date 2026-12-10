{
  lib,
  username,
  xremap,
  ...
}:
let
  magicKeyboard = "Apple Inc. Magic Keyboard";
  keyball = "Yowkees Keyball44";
  weztermAppId = "org.wezfurlong.wezterm";
  slackNumberRemap = lib.listToAttrs (
    map (n: lib.nameValuePair "Super-${toString n}" "C-${toString n}") (lib.range 1 9)
  );
  commonRemap = {
    "CapsLock" = "Ctrl_L";
    "KEY_102ND" = "KEY_GRAVE";
  };
in
{
  imports = [ xremap.nixosModules.default ];

  hardware.uinput.enable = true;
  users.groups.uinput.members = [ username ];
  users.groups.input.members = [ username ];
  services.xremap = {
    enable = true;
    userName = username;
    #withWlroots = true;
    withNiri = true;
    watch = true;
    serviceMode = "user";
    config = {
      keypress_delay_ms = 20;
      modmap = [
        {
          name = "Global";
          remap = commonRemap // {
            "Alt_R" = "Ctrl_R";
          };
          device = {
            "not" = [
              keyball
              magicKeyboard
            ];
          };
        }
        {
          name = "Magic Keyboard";
          remap = commonRemap // {
            "Super_R" = "Ctrl_R";
            "Alt_L" = "Super_L";
            "Super_L" = "Alt_L";
          };
          device = {
            "only" = [
              magicKeyboard
            ];
          };
        }
      ];
      keymap = [
        {
          name = "Keyball in WezTerm";
          device.only = [ keyball ];
          application.only = [ weztermAppId ];
          remap = {
            delete = "C-d";
            right = "C-f";
            left = "C-b";
            up = "C-p";
            down = "C-n";
          };
        }
        {
          name = "Default";
          application.not = [
            weztermAppId
            "emacs"
          ];
          remap = {
            # Cursor
            "C-b".with_mark = "left";
            "C-f".with_mark = "right";
            "C-p".with_mark = "up";
            "C-n".with_mark = "down";

            # Forward/Backward word
            "Alt-b".with_mark = "C-left";
            "Alt-f".with_mark = "C-right";

            # Beginning/End of line
            "C-a".with_mark = "home";
            "C-e".with_mark = "end";

            # # Page up/down
            "Alt-v".with_mark = "pageup";
            "C-v".with_mark = "pagedown";

            # Beginning/End of file
            "Alt-Shift-comma".with_mark = "C-home";
            "Alt-Shift-dot".with_mark = "C-end";

            # Newline
            "C-m" = "enter";

            # Copy
            "Super-x" = [
              "C-x"
              {
                set_mark = false;
              }
            ];
            "Super-c" = [
              "C-c"
              {
                set_mark = false;
              }
            ];
            "Super-v" = [
              "C-v"
              {
                set_mark = false;
              }
            ];

            # Delete
            "C-d" = [
              "delete"
              {
                set_mark = false;
              }
            ];
            "Alt-d" = [
              "C-delete"
              {
                set_mark = false;
              }
            ];
            "C-h" = "backspace";

            # Kill line
            "C-k" = [
              "Shift-end"
              "C-x"
              {
                set_mark = false;
              }
            ];

            # set mark next word continuously.
            "C-Alt-space" = [
              "C-Shift-right"
              {
                set_mark = true;
              }
            ];

            # Undo
            "C-z" = "Super-z";
            "C-slash" = [
              "C-z"
              {
                set_mark = false;
              }
            ];

            # Mark
            "C-space" = {
              set_mark = true;
            };

            # Cancel
            "C-g" = [
              "esc"
              {
                set_mark = false;
              }
            ];

            # Disable accidental quit in GUI apps.
            "C-q" = null;

            # # C-x YYY
            # "C-x" = {
            #   remap = {
            #     # C-x h (select all)
            #     h = [
            #       "C-home"
            #       "C-a"
            #       {
            #         set_mark = true;
            #       }
            #     ];
            #     "C-s" = "C-s";
            #     "C-c" = "C-q";
            #   };
            # };

            # Super -> Ctrl
            "Super-a" = "C-a";
            "Super-w" = "C-w";
          };
        }
        # {
        #   name = "Default Forward word";
        #   application.not = [
        #     weztermAppId
        #     "emacs"
        #     "vivaldi-stable"
        #   ];
        #   remap = {
        #     "Super-f" = {
        #       with_mark = "C-right";
        #     };
        #   };
        # }
        {
          name = "Wezterm";
          application.only = [ weztermAppId ];
          remap = {
            "Ctrl_R-c" = "C-Shift-c";
            "Ctrl_R-v" = "C-Shift-v";
            # for emacs ddskk in wezterm
            "C-Shift-j" = "C-j";
          };
        }
        {
          name = "Slack";
          application.only = [ "slack" ];
          remap = slackNumberRemap // {
            "Super-Shift-a" = "C-Shift-a";
            "Super-a" = "C-Shift-a";
            "Super-k" = "C-k";
            "Super-g" = "C-g";
            "C-Super-m" = "C-Enter";
          };
        }
        {
          name = "Vivaldi";
          application.only = [ "vivaldi-stable" ];
          remap = {
            "Super-e" = "Alt-Shift-i";
            "Super-BTN_LEFT" = "C-BTN_LEFT";

            # Search
            "Super-f" = "C-f";

          };
        }
      ];
    };
  };
}
