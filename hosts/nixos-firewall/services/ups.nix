{ config, lib, ... }:

{
  power.ups = {
    enable = true;
    mode = "netserver";
    ups = {
      /*
        APC Smart UPS with NMC2 card (AP9631).
        Had to run "snmp -c1 public -n1 0.0.0.0" to allow access for SNMPv1
        No need to set privProtocol=AES as claimed in https://networkupstools.org/stable-hcl.html
      */
      "apc-rack-pdu01" = {
        driver = "snmp-ups";
        summary = ''
          mibs=apcc
          snmp_version=v1
        '';
        port = "apc-rack-pdu01.infra.franta.us";
      };
      "apc-usb" = {
        driver = "usbhid-ups";
        port = "auto";
      };
    };
    users."nut-admin" = {
      passwordFile = config.sops.secrets."nut/adminPassword".path;
      upsmon = "primary";
    };
    users."nut-view" = {
      passwordFile = config.sops.secrets."nut/viewPassword".path;
      upsmon = "secondary";
    };
    upsd.listen = [
      {
        address = "0.0.0.0";
      }
      {
        address = "::";
      }
    ];
    upsmon.monitor = {
      "apc-rack-pdu01" = {
        system = "apc-rack-pdu01@localhost";
        user = "nut-admin";
        powerValue = 1; # Number of power supplies that the UPS feeds on this system
        passwordFile = config.sops.secrets."nut/adminPassword".path;
      };
      # TODO: Cannot be seen for some reason
      # "apc-usb" = {
      #   system = "apc-usb@localhost";
      #   user = "nut-admin";
      #   powerValue = 0; # Number of power supplies that the UPS feeds on this system
      #   passwordFile = config.sops.secrets."ups/apcPassword".path;
      # };
    };
  };
  services.avahi.extraServiceFiles.nut = lib.mkIf config.services.avahi.enable ''
    <?xml version="1.0" standalone="no"?>
    <!DOCTYPE service-group SYSTEM "avahi-service.dtd">
    <service-group>
      <name replace-wildcards="yes">%h</name>
      <service>
        <type>_nut._tcp</type>
        <port>3493</port>
      </service>
    </service-group>
  '';
  services.prometheus.exporters.nut = {
    enable = true;
  };
  systemd.services.upsd = {
    wants = [ "network-online.target" ];
  };
  systemd.services.upsdrv = {
    /*
      apc-rack-pdu01 resolves a DNS hostname over the network, but upsdrv.service
      upstream only depends on upsd.service, not on the network being reachable.
      upsdrvctl also aborts (and kills already-started drivers, e.g. apc-usb) if
      any one driver in the batch fails to start, so a boot-time or transient DNS
      failure takes down both UPS connections. Wait for network-online.target and
      retry on failure so transient DNS blips self-heal instead of needing a
      manual restart.
    */
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    serviceConfig = {
      Restart = "on-failure";
      RestartSec = "10s";
    };
  };
  networking.nftables.firewall.rules = {
    allow_nut_access = {
      from = [
        "wifi"
        "iot"
        "lab_space"
      ];
      to = [ "fw" ];
      allowedTCPPorts = [ 3493 ];
    };
    allow_nut_exporter = {
      from = [
        "iot"
        "lab_space"
      ];
      to = [ "fw" ];
      allowedTCPPorts = [ config.services.prometheus.exporters.nut.port ];
    };
  };
  sops.secrets."nut/adminPassword" = {
    sopsFile = ../secrets.yaml;
  };
  sops.secrets."nut/viewPassword" = {
    sopsFile = ../../common/secrets.yaml;
  };
}
