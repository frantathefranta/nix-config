{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

{
  imports = [ ./packages ];
  programs.pi-coding-agent = {
    enable = true;
    package = pkgs.pi-coding-agent;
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
      enabledModels = lib.unique [
        config.services.ai.workModel
        "openwebui/qwen35-122b-fp8"
        config.services.ai.personalModel
      ];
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
