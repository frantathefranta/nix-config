{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (config.services.ai) workModel;
  openEmacs = pkgs.writeShellScript "herdr-open-emacs" ''
    cd -- "''${HERDR_ACTIVE_PANE_CWD:-.}" || exit 1
    lisp_string() { ${lib.getExe pkgs.jq} -cn --arg value "$1" '$value'; }
    directory=$(lisp_string "$PWD") || exit 1

    case "$1" in
      file)
        if root=$(${lib.getExe pkgs.git} rev-parse --show-toplevel 2>/dev/null); then
          cd -- "$root" || exit 1
        fi
        IFS= read -r -d "" file < <(
          ${lib.getExe pkgs.fd} --type f --hidden --exclude .git --print0 |
            ${lib.getExe pkgs.fzf} --read0 --print0 --no-multi --prompt 'File> '
        ) || exit 0
        file=$(lisp_string "$PWD/$file") || exit 1
        action="(find-file $file)"
        ;;
      magit) action="(magit-status directory)" ;;
      *) exit 2 ;;
    esac

    unset ALTERNATE_EDITOR
    # Use eval only: --reuse-frame can create a frame, which Doom gives its own workspace.
    exec emacsclient --no-wait --suppress-output --eval "
      (let ((frame (seq-find (lambda (f) (and (display-graphic-p f) (not (frame-parent f))))
                             (frame-list))))
        (unless frame (user-error \"Open an Emacs frame first\"))
        (with-selected-frame frame
          (let* ((directory (file-name-as-directory $directory))
                 (default-directory directory))
            (require 'projectile)
            (when-let* ((root (projectile-project-root)))
              (let ((+workspaces-on-switch-project-behavior t)
                    (current-prefix-arg '(4)))
                (+workspaces-switch-to-project-h root)))
            $action)
          (select-frame-set-input-focus frame)))"
  '';
in
{
  # Start Pi before Fish reads any input, but only in splits opened by the Pi binding.
  programs.fish.interactiveShellInit = lib.mkBefore /* fish */ ''
    if set -q HERDR_PI_MODEL
      set -l model "$HERDR_PI_MODEL"
      set -e HERDR_PI_MODEL
      exec env HERDR_AGENT=pi pi --model "$model"
    end
  '';

  programs.herdr = {
    enable = true;
    # Preserve other settings changed in Herdr, while keeping the theme,
    # shell, and keybindings below declarative.
    mutableSettings = true;
    settings = {
      onboarding = false;
      theme = {
        name = "terminal";
        auto_switch = false;
        # Match tmux Nova's bar and inactive tabs. Herdr uses panel_bg as
        # active-tab text, so lighten Nova's blue to keep the label readable.
        custom = {
          panel_bg = "#44475a";
          surface0 = "#44475a";
          overlay0 = "#f8f8f2";
          overlay1 = "#f8f8f2";
          accent = "#aab6df";
        };
      };
      ui = {
        tab_bar_position = "bottom";
        prompt_new_tab_name = false;
        pane_outer_borders = false;
        pane_gaps = false;
        pane_scrollbars = false;
        sidebar_start_collapsed = true;
        sidebar_collapsed_mode = "compact";
      };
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
                ${lib.optionalString (workModel != null) "*/sessions/work/herdr.sock) model=${lib.escapeShellArg workModel} ;;"}
                *) exit 0 ;;
              esac
              cd -- "''${HERDR_ACTIVE_PANE_CWD:-.}" || exit 1
              # Herdr's pane binding opens zoomed. Pass the model to Fish in a regular split.
              exec "$HERDR_BIN_PATH" pane split --pane "$HERDR_ACTIVE_PANE_ID" \
                --direction right --focus --cwd "$PWD" --env "HERDR_PI_MODEL=$model"
            '';
          }
          {
            key = "prefix+alt+f";
            type = "popup";
            description = "Pick a file with fzf and edit it in Emacs";
            command = "${openEmacs} file";
            width = "80%";
            height = "80%";
          }
          {
            key = "prefix+alt+m";
            type = "shell";
            description = "Open Magit in the Emacs project workspace";
            command = "${openEmacs} magit";
          }
        ];
      };
    };
  };
}
