{ config, ... }:
let
  hostname = "hass.infra.franta.us";
  backendIPv4 = "10.0.20.30";
  backendIPv6 = "2600:1702:6630:3fe1:10:0:20:30";
in
{
  services.caddy = {
    enable = true;
    globalConfig = ''
      auto_https disable_redirects
      servers {
        protocols h1 h2
      }
    '';
    virtualHosts.${hostname} = {
      listenAddresses = [ "0.0.0.0" ];
      useACMEHost = hostname;
      extraConfig = ''
        reverse_proxy https://${backendIPv4} {
          header_up Host ${hostname}
          transport http {
            tls_server_name ${hostname}
          }
        }
      '';
    };
  };

  security.acme.certs.${hostname} = {
    dnsProvider = "cloudflare";
    dnsResolver = "1.1.1.1:53";
    environmentFile = config.sops.secrets."acme/cloudflare".path;
    group = config.services.caddy.group;
  };

  networking.nftables.firewall = {
    zones.homeassistant_v6.ipv6Addresses = [ backendIPv6 ];
    rules = {
      allow_homeassistant_ipv4_edge = {
        from = [ "untrusted" ];
        to = [ "fw" ];
        extraLines = [ "meta nfproto ipv4 tcp dport 443 accept" ];
      };
      allow_homeassistant_ipv6_direct = {
        from = [ "untrusted" ];
        to = [ "homeassistant_v6" ];
        allowedTCPPorts = [ 443 ];
      };
    };
  };
}
