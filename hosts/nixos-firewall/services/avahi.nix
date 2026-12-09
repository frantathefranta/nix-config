{
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    nssmdns6 = true;
    openFirewall = false;
    debug = true;
    settings = {
      server.allow-interfaces = [
        "lan0.20"
        "lan0.50"
      ];
      publish = {
        disable-publishing = false;
        publish-addresses = true;
      };
      reflector.enable-reflector = true;
    };
  };
}
