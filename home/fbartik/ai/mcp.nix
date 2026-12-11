{ config, lib, ... }:

{
  programs.mcp = {
    enable = true;
    servers.atuin = {
      command = lib.getExe config.programs.atuin.package;
      args = [ "mcp" ];
      # In Pi, expose threads without exposing shell history or command output.
      exposure = "hidden";
      toolExposure."atuin_threads_*" = "deferred";
    };
  };

  home.file."${config.programs.pi-coding-agent.configDir}/mcp.json".source =
    config.xdg.configFile."mcp/mcp.json".source;
}
