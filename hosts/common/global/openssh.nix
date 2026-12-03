{
  outputs,
  lib,
  config,
  ...
}: let
  fqdnList = builtins.attrNames outputs.nixosConfigurations;
  hosts = builtins.filter (h: h != "installer-iso") (
    map (fqdn: builtins.head (lib.strings.splitString "." fqdn)) fqdnList
  );

  # Sops needs acess to the keys before the persist dirs are even mounted; so
  # just persisting the keys won't work, we must point at /persist
  # hasOptinPersistence = config.environment.persistence ? "/persist";
in {
  services.openssh = {
    enable = true;
    settings = {
      # Harden
      PasswordAuthentication = false;
      PermitRootLogin = lib.mkDefault "no";
      # Require hybrid post-quantum key exchange without classical fallback.
      KexAlgorithms = lib.mkDefault [ "mlkem768x25519-sha256" ];

      # Automatically remove stale sockets
      StreamLocalBindUnlink = true;
      # Allow forwarding ports to everywhere
      GatewayPorts = "clientspecified";
      # Let WAYLAND_DISPLAY be forwarded
      # AcceptEnv = "WAYLAND_DISPLAY";
      X11Forwarding = lib.mkIf (config.services.xserver.enable == true) true;
    };

    hostKeys = [
      {
        path = "/etc/ssh/ssh_host_ed25519_key";
        # path = "${lib.optionalString hasOptinPersistence "/persist"}/etc/ssh/ssh_host_ed25519_key";
        type = "ed25519";
      }
    ];
  };

  programs.ssh = {
    # Each hosts public key
    knownHosts = lib.genAttrs hosts (hostname: {
      publicKeyFile = ../../${hostname}/ssh_host_ed25519_key.pub;
      extraHostNames =
        [
          "${hostname}.infra.franta.us"
        ]
        ++
        # Alias for localhost if it's the same host
        (lib.optional (hostname == config.networking.hostName) "localhost");
        # Alias to m7.rs and git.m7.rs if it's alcyone
        # ++ (lib.optionals (hostname == "alcyone") [
        #   "m7.rs"
        #   "git.m7.rs"
        # ]);
    });
  };

  # Passwordless sudo when SSH'ing with keys
  # security.pam.sshAgentAuth = {
  #   enable = true;
  #   authorizedKeysFiles = ["/etc/ssh/authorized_keys.d/%u"];
  # };
}
