{ config, ... }:

{
  security.acme = {
    acceptTerms = true;
    defaults = {
      email = "fb@franta.us";
      dnsProvider = "cloudflare";
      dnsResolver = "1.1.1.1:53";
      environmentFile = config.sops.secrets."acme/cloudflare".path;
    };
  };
  sops.secrets."acme/cloudflare".sopsFile = ../secrets.yaml;
}
