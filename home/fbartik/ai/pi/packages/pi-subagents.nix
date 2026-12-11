{
  pkgs,
  ...
}: let
  pisubAgents = pkgs.buildPiPackage {
    pname = "pi-subagents";
    version = "0.90.0";
    src = pkgs.fetchFromGitHub {
      owner = "nicobailon";
      repo = "pi-subagents";
      rev = "f8248a7d0851df3dec8313764bd0be89d261003d";
      hash = "sha256-I8vK89gZ2o6nTL3N0vvE2/BHJVGJMS4m/VspBlsGYvE=";
    };
    npmDepsHash = "sha256-JCa1btDHqg3rXQ4lby6K5lNtc8sP4XKj+8jc63lXtkg=";
  };
in {
  programs.pi-coding-agent.settings.packages = [pisubAgents];
}
