{
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib) mkIf;
  packageNames = map (p: p.pname or p.name or null) config.home.packages;
  hasPackage = name: lib.any (x: x == name) packageNames;
  hasEza = hasPackage "eza";
  hasSpecialisationCli = hasPackage "specialisation";
  # hasAwsCli = hasPackage "awscli2";
  hasNeomutt = config.programs.neomutt.enable;
in
{
  programs.fish = {
    shellAbbrs = rec {
      doom = "~/.config/emacs/bin/doom";
      jqless = "jq -C | less -r";

      em = "emacsclient -nw";

      n = "nix";
      nd = "nix develop -c $SHELL";
      ns = "nix shell";
      nsn = "nix shell nixpkgs#";
      nb = "nix build";
      nbn = "nix build nixpkgs#";
      nf = "nix flake";
      nrepl = "nix repl .#";

      nr = "nixos-rebuild --flake .";
      nrs = "nixos-rebuild --flake . switch";
      snr = "sudo nixos-rebuild --flake .";
      snrs = "sudo nixos-rebuild --flake . switch";
      hm = "home-manager --flake .";
      hms = "home-manager --flake . switch";

      s = mkIf hasSpecialisationCli "specialisation";

      ls = mkIf hasEza "eza";
      exa = ls;

      mutt = mkIf hasNeomutt "neomutt";
      m = mutt;

      # aws-switch = mkIf hasAwsCli "export AWS_PROFILE=(aws configure list-profiles | fzf)";
      # awssw = aws-switch;
    }
    // lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
      sftp = "${pkgs.openssh}/bin/sftp";
    };
    shellAliases = {
      # Clear screen and scrollback
      clear = "printf '\\033[2J\\033[3J\\033[1;1H'";
    };
    functions = {
      # Disable greeting
      fish_greeting = "";
      # Merge history when pressing up
      up-or-search = lib.readFile ./up-or-search.fish;
      # Check stuff in PATH
      nix-inspect = /* fish */ ''
        set -s PATH | grep "PATH\[.*/nix/store" | cut -d '|' -f2 |  grep -v -e "-man" -e "-terminfo" | perl -pe 's:^/nix/store/\w{32}-([^/]*)/bin$:\1:' | sort | uniq
      '';
      __fish_complete_bash = /* fish */ ''
        set cmd (commandline -cp)
        bash -ic "source ${./get-bash-completions.sh}; get_completions '$cmd'"
      '';
      # ssm: browse the nix-generated host list (~/.ssh/nix_hosts). fish has no
      # `VAR=x cmd` prefix, so set SSM_SSH_CONFIG_PATH via `env`; `command` calls
      # the real binary so the function does not recurse into itself.
      ssm = "env SSM_SSH_CONFIG_PATH=$HOME/.ssh/nix_hosts command ssm $argv";
    };
    shellInit =
      /* fish */ ''
        # Pin SSH_AUTH_SOCK to the fixed symlink path inside tmux so agent
        # forwarding works across reconnects regardless of session environment.
        if set -q TMUX
          set -gx SSH_AUTH_SOCK $HOME/.ssh/ssh_auth_sock
        end
      ''
      + lib.optionalString pkgs.stdenv.hostPlatform.isDarwin /* fish */ ''
        # Source Nix profile scripts for non-system fish on Darwin
        if test -e /nix/var/nix/profiles/default/etc/profile.d/nix.fish
          source /nix/var/nix/profiles/default/etc/profile.d/nix.fish
        end
        if test -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.fish
          source /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.fish
        end
        # fish_user_paths (universal var) is prepended before inherited PATH on every shell start.
        # In nested shells (tmux), this pushes entries like homebrew in front of the inherited nix
        # paths, while the nix.fish guard (__ETC_PROFILE_NIX_SOURCED) prevents re-anchoring them.
        # Unconditionally move nix paths to front to fix ordering in every shell.
        fish_add_path --prepend --global --move /nix/var/nix/profiles/default/bin
        if test -d $HOME/.local/state/nix/profile/bin
          fish_add_path --prepend --global --move $HOME/.local/state/nix/profile/bin
        else if test -d $HOME/.nix-profile/bin
          fish_add_path --prepend --global --move $HOME/.nix-profile/bin
        end
      '';
    interactiveShellInit = /* fish */ ''
      # Open command buffer in editor when alt+e is pressed
      bind \ee edit_command_buffer

      set -g __fish_git_prompt_showcolorhints true

      # Use terminal colors
      set -x fish_color_autosuggestion      brblack
      set -x fish_color_cancel              -r
      set -x fish_color_command             brgreen
      set -x fish_color_comment             brmagenta
      set -x fish_color_cwd                 green
      set -x fish_color_cwd_root            red
      set -x fish_color_end                 brmagenta
      set -x fish_color_error               brred
      set -x fish_color_escape              brcyan
      set -x fish_color_history_current     --bold
      set -x fish_color_host                normal
      set -x fish_color_host_remote         yellow
      set -x fish_color_match               --background=brblue
      set -x fish_color_normal              normal
      set -x fish_color_operator            cyan
      set -x fish_color_param               brblue
      set -x fish_color_quote               yellow
      set -x fish_color_redirection         bryellow
      set -x fish_color_search_match        'bryellow' '--background=brblack'
      set -x fish_color_selection           'white' '--bold' '--background=brblack'
      set -x fish_color_status              red
      set -x fish_color_user                brgreen
      set -x fish_color_valid_path          --underline
      set -x fish_pager_color_completion    normal
      set -x fish_pager_color_description   yellow
      set -x fish_pager_color_prefix        'white' '--bold' '--underline'
      set -x fish_pager_color_progress      'brwhite' '--background=cyan'

      if test "$TERM" = "dumb"
        function fish_prompt
          echo "\$ "
        end

        function fish_right_prompt; end
        function fish_greeting; end
        function fish_title; end
      else
        # Keep the built-in prompt synchronous, but compute its Git segment in a worker.
        set -g async_prompt_functions fish_vcs_prompt
        set -g async_prompt_inherit_variables __fish_git_prompt_showcolorhints
        # direnv-instant uses SIGUSR1 to tell fish to load the environment.
        set -g async_prompt_signal_number SIGUSR2
        source ${pkgs.fishPlugins.async-prompt.src}/conf.d/__async_prompt.fish
      end
    '';
  };
}
