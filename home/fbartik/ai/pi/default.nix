{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  sandboxedPi = pkgs.writeShellScriptBin "pi" ''
    # Herdr sees nono in the foreground, including when it restores a Pi session.
    if [ "''${HERDR_ENV:-}" = 1 ]; then
      export HERDR_AGENT=pi
    fi
    exec ${lib.getExe pkgs.nono} run --profile pi --allow-cwd -- ${lib.getExe pkgs.pi-coding-agent} "$@"
  '';
in
{
  imports = [ ./packages ];
  programs.pi-coding-agent = {
    enable = true;
    # Herdr restores sessions by running `pi` from PATH, not via a shell alias.
    package = pkgs.symlinkJoin {
      name = "pi-coding-agent-sandboxed-${lib.getVersion pkgs.pi-coding-agent}";
      inherit (pkgs.pi-coding-agent) meta;
      paths = [ pkgs.pi-coding-agent ];
      postBuild = ''
        ln -sfn ${lib.getExe sandboxedPi} "$out/bin/pi"
      '';
    };
    extraPackages = [
      pkgs.python3
    ];
    context = ./context.md;
    settings = {
      compaction = {
        enabled = true;
        keepRecentTokens = 20000;
        reserveTokens = 16384;
      };
      enableInstallTelemetry = false;
      extensions = [ ./extensions ];
      skills = [ ./skills ];
      defaultProvider = "openwebui";
      enabledModels = lib.unique (
        lib.optional (config.services.ai.workModel != null) config.services.ai.workModel
        ++ [ config.services.ai.personalModel ]
      );
      tuiMode = "regular";
    };
  };
  home.sessionVariables = {
    PI_SKIP_VERSION_CHECK = true;
    PI_TELEMETRY = false;
    OPENWEBUI_BASE_URL = "https://pzs0708.ai-alpha.osc.edu/api";
  };
  home.packages = [
    inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.pi-acp
  ];
}
