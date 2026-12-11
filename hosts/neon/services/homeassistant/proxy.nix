{
  config,
  lib,
  pkgs,
  ...
}:
let
  hostname = "hass.${config.networking.domain}";
  esphomeHostname = "esphome.${config.networking.domain}";
  inherit (config.virtualisation.quadlet.pods.home-assistant.podConfig) ip ip6;
  esphomeAllowedSubnets = config.virtualisation.quadlet.networks.ha-vlan20.networkConfig.subnets ++ [
    "2600:1702:6630:3fe4::/64" # WireGuard
  ];
  tls = "tls /certs/fullchain.pem /certs/key.pem";
  bind = "bind ${ip} [${ip6}]";
in
{
  virtualisation.quadlet.containers.podman-caddy = {
    autoStart = false; # Started by the pod.
    unitConfig = {
      After = [ "acme-${hostname}.service" ];
      Requires = [ "acme-${hostname}.service" ];
    };
    serviceConfig.RestartSec = "2s"; # Allow IPv6 duplicate-address detection to finish.
    containerConfig = {
      name = "caddy";
      pod = config.virtualisation.quadlet.pods.home-assistant.ref;
      image = "docker.io/library/caddy:2.11.9";
      volumes = [
        "${pkgs.writeText "Caddyfile" ''
          {
            admin off
            auto_https disable_redirects
            servers {
              trusted_proxies static 10.0.20.1/32
              trusted_proxies_strict
            }
          }

          ${hostname} {
            ${bind}
            ${tls}
            reverse_proxy 127.0.0.1:8123 {
              # Keep Home Assistant's trusted-proxy list limited to loopback.
              header_up X-Forwarded-For {client_ip}
            }
          }

          ${esphomeHostname} {
            ${bind}
            ${tls}
            # This listener also accepts WAN IPv6 for Home Assistant.
            @esphomeAllowed remote_ip ${lib.concatStringsSep " " esphomeAllowedSubnets}
            handle @esphomeAllowed {
              reverse_proxy 127.0.0.1:6052
            }
            handle {
              respond 403
            }
          }
        ''}:/etc/caddy/Caddyfile:ro"
        "${config.security.acme.certs.${hostname}.directory}:/certs:ro"
      ];
    };
  };

  security.acme = {
    acceptTerms = true;
    defaults.email = "fb@franta.us";
    certs.${hostname} = {
      extraDomainNames = [ esphomeHostname ];
      dnsProvider = "cloudflare";
      dnsResolver = "1.1.1.1:53";
      environmentFile = config.sops.secrets."acme/cloudflare".path;
      reloadServices = [ "podman-caddy.service" ];
    };
  };

  sops.secrets."acme/cloudflare" = {
    sopsFile = ../../secrets.yaml;
  };

  networking.domains.subDomains = lib.genAttrs [ hostname esphomeHostname ] (_: {
    a.data = [ ip ];
    aaaa.data = [ ip6 ];
  });
}
