{
  config,
  lib,
  pkgs,
  ...
}:
{
  programs.herdr = {
    enable = true;
    # Preserve other settings changed in Herdr, while keeping the theme,
    # shell, and keybindings below declarative.
    mutableSettings = true;
    settings = {
      onboarding = false;
      theme = {
        name = "terminal";
        auto_switch = true;
      };
      ui.tab_bar_position = "bottom";
      terminal = {
        default_shell = "${pkgs.fish}/bin/fish";
        new_cwd = "follow";
      };
      keys = {
        prefix = "ctrl+space";
        previous_workspace = "alt+shift+k";
        next_workspace = "alt+shift+j";
        switch_workspace = "prefix+shift+1..9";
        previous_agent = "prefix+k";
        next_agent = "prefix+j";
        new_tab = "prefix+c";
        previous_tab = "prefix+ctrl+h";
        next_tab = "prefix+ctrl+l";
        split_vertical = "prefix+_"; # Side by side, like tmux split-window -h.
        split_horizontal = "prefix+minus";
        cycle_pane_previous = "prefix+[";
        cycle_pane_next = "prefix+]";
        focus_pane_left = "alt+h";
        focus_pane_down = "alt+j";
        focus_pane_up = "alt+k";
        focus_pane_right = "alt+l";
        copy_mode = "prefix+enter";
        close_pane = "prefix+x";
        close_tab = "prefix+shift+x";
        detach = "prefix+d";
        command = [
          {
            key = "prefix+alt+p";
            type = "shell";
            description = "Open sandboxed Pi in a split to the right";
            command = ''
              # The command's socket identifies the active session, even with multiple sessions running.
              case "''${HERDR_SOCKET_PATH:-}" in
                */sessions/personal/herdr.sock) model=${lib.escapeShellArg config.services.ai.personalModel} ;;
                */sessions/work/herdr.sock) model=${lib.escapeShellArg config.services.ai.workModel} ;;
                *) printf '%s\n' 'Open Pi from the personal or work Herdr session.' >&2; exit 1 ;;
              esac
              cd -- "''${HERDR_ACTIVE_PANE_CWD:-.}" || exit 1
              # Herdr's pane binding opens zoomed; split the originating pane explicitly.
              split=$("$HERDR_BIN_PATH" pane split --pane "$HERDR_ACTIVE_PANE_ID" \
                --direction right --focus --cwd "$PWD" --env "HERDR_PI_MODEL=$model") || exit 1
              pane=$(printf '%s\n' "$split" | ${pkgs.jq}/bin/jq -er '.result.pane.pane_id') || exit 1
              # Send Enter separately: pane run can leave the command unsubmitted in Fish.
              # Use exec so the split closes when Pi exits.
              "$HERDR_BIN_PATH" pane send-text "$pane" \
                'exec env HERDR_AGENT=pi nono run --profile pi -- pi --model "$HERDR_PI_MODEL"' || exit 1
              exec "$HERDR_BIN_PATH" pane send-keys "$pane" enter
            '';
          }
          {
            key = "prefix+alt+m";
            type = "shell";
            description = "Open Magit in graphical Emacs for the focused pane";
            command = ''
              cd -- "''${HERDR_ACTIVE_PANE_CWD:-.}" || exit 1
              unset ALTERNATE_EDITOR
              exec emacsclient --reuse-frame --suppress-output --eval '
                (progn
                  (require (quote magit))
                  (let ((repo (magit-toplevel default-directory)))
                    (unless repo
                      (user-error "Not inside a Git repository"))
                    (magit-status repo)
                    (select-frame-set-input-focus (selected-frame))))'
            '';
          }
        ];
      };
    };
  };
}
