{
  config,
  inputs,
  lib,
  ...
}:

let
  powerdnsDns = import ../powerdns.nix;
  isInfraHost = config.networking.domain == "infra.franta.us";
in
{
  imports = [
    inputs.nixos-dns.nixosModules.dns
  ];

  config = lib.mkMerge [
    {
      networking.domains = {
        enable = true;
        baseDomains =
          { "franta.dn42" = { }; }
          // lib.optionalAttrs isInfraHost { "infra.franta.us" = { }; }
          // lib.optionalAttrs (config.networking.domain == "cloud.franta.us") { "cloud.franta.us" = { }; };
      };
    }
    (lib.mkIf isInfraHost {
      # Resolve through the PowerDNS recursor running on nixos-firewall.
      networking.nameservers = lib.mkDefault powerdnsDns.resolvers;

      # Do not fall back to systemd-resolved's built-in public resolvers (8.8.8.8, 8.8.4.4).
      services.resolved.settings.Resolve.FallbackDNS = [ ];
    })
  ];
}
