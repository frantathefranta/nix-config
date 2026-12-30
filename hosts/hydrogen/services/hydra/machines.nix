{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
{
  # Builders authenticate with the shared bearer token in
  # hydra/builder-token. Listen dual-stack so LAN builders (lanthanum) can
  # connect directly via hydrogen.infra.franta.us; the ARM builder still comes
  # in over the reverse tunnel, which now forwards its remote socket to this
  # loopback listener.
  services.hydra.queueRunner = {
    grpc.address = "[::]";
    grpc.port = 50051;
    settings = {
      maxUnsupportedTimeInS = 30;
      tokenPaths = [ config.sops.secrets."hydra/builder-token".path ];
      # Throttle new builder jobs under CPU/memory/IO pressure (PSI) so the
      # workstation stays responsive even with maxJobs = 8 on lanthanum.
      machineFreeFn = "DynamicWithMaxJobLimit";
    };
  };
  # The host firewall is enabled by the server role; open the builder port.
  networking.firewall.allowedTCPPorts = [ 50051 ];

  services.hydra-builder = {
    enable = true;
    queueRunnerAddr = "http://127.0.0.1:50051";
    authorizationFile = config.sops.secrets."hydra/builder-token".path;
    settings = {
      systems = [ "x86_64-linux" "aarch64-linux" "i686-linux" ];
      maxJobs = 1;
      supportedFeatures = [ "kvm" "big-parallel" "nixos-test" ];
    };
  };

  programs.ssh.knownHosts.hydra-arm-builder = {
    hostNames = [ "nix-oci.cloud.franta.us" ];
    publicKeyFile = "${inputs.nix-cloud-src}/hosts/nix-oci/ssh_host_ed25519_key.pub";
  };

  systemd.services.hydra-builder-tunnel = {
    description = "Forward the Hydra queue runner to the ARM builder";
    wants = [ "network-online.target" ];
    after = [ "network-online.target" "sops-nix.service" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      User = config.users.users.hydra.name;
      Group = config.users.users.hydra.group;
      ExecStart = lib.escapeShellArgs [
        "${pkgs.openssh}/bin/ssh"
        "-NT"
        "-i" config.sops.secrets."hydra/nix-ssh-key".path
        "-o" "BatchMode=yes"
        "-o" "IdentitiesOnly=yes"
        "-o" "StrictHostKeyChecking=yes"
        "-o" "ExitOnForwardFailure=yes"
        "-o" "ServerAliveInterval=30"
        "-o" "ServerAliveCountMax=3"
        "-R" "/run/hydra-tunnel/queue-runner.sock:127.0.0.1:50051"
        "hydra-tunnel@nix-oci.cloud.franta.us"
      ];
      Restart = "always";
      RestartSec = "5s";
      NoNewPrivileges = true;
      ProtectSystem = "strict";
      ProtectHome = true;
      PrivateTmp = true;
    };
  };
}
