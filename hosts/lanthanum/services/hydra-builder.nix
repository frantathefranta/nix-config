{ config, ... }:

{
  sops.secrets."hydra/builder-token" = {
    sopsFile = ../../common/secrets.yaml;
    owner = "hydra-builder";
    group = "hydra";
    mode = "0400";
    restartUnits = [ "hydra-builder.service" ];
  };

  services.hydra-builder = {
    enable = true;
    queueRunnerAddr = "http://hydrogen.infra.franta.us:50051";
    authorizationFile = config.sops.secrets."hydra/builder-token".path;
    settings = {
      maxJobs = 8;
      buildCores = 4;
      speedFactor = 4;
      systems = [ "x86_64-linux" "aarch64-linux" ];
    };
  };
}
