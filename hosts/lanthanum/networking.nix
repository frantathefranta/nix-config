{ config, ... }:
{
  networking = {
    nftables.enable = true;
    firewall.interfaces.eno1.allowedTCPPorts = [
      # 179
      22000
    ];
    firewall.interfaces.eno1.allowedUDPPorts = [
      21027
      22000
      # 3784 # BFD messages
      # 3785 # BFD messages
    ];
    # firewall.extraCommands = ''
    #   iptables -A nixos-fw -p 89 -j nixos-fw-accept -m comment --comment "Allow OSPF multicast"
    #   ip6tables -A nixos-fw -p 89 -j nixos-fw-accept -m comment --comment "Allow OSPF multicast"
    # '';

    interfaces.eno1.wakeOnLan.enable = true;
  };
  systemd.network = {
    enable = true;
    networks."10-lo" = {
      matchConfig.Name = "lo";
      address = [ "10.0.0.99/32" ];
    };
    networks."10-eno1" = {
      matchConfig.Name = "eno1";
      address = [ "${config.meta.ipam.host.ipv4}/24" ];
      networkConfig = {
        IPv6AcceptRA = true;
        EmitLLDP = true;
      };
      ipv6AcceptRAConfig = {
        Token = "::${config.meta.ipam.host.ipv6Suffix}";
      };
      dns = config.networking.nameservers;
      domains = [
        "internal"
        "franta.us"
        "infra.franta.us"
      ];
      routes = [
        {
          Gateway = "10.32.10.254";
          Destination = "0.0.0.0/0";
        }
      ];
    };
  };
  # services.frr = {
  #   bfdd.enable = true;
  #   bgpd.enable = true;
  #   ospfd.enable = true;
  #   ospf6d.enable = true;
  #   config = ''
  #     router bgp 65032
  #       bgp router-id 10.0.0.99
  #       bgp log-neighbor-changes
  #       no bgp ebgp-requires-policy
  #       no bgp hard-administrative-reset
  #       no bgp graceful-restart notification
  #       no bgp network import-check
  #       neighbor eno1 arista01
  #       neighbor eno1 interface v6only remote-as 65033
  #       address-family ipv4 unicast
  #         network 10.0.0.99/32
  #       exit-address-family
  #       address-family ipv6 unicast
  #         neighbor eno1 activate
  #       exit-address-family
  #     ip prefix-list loopbacks_ips seq 10 permit 0.0.0.0/0 le 32
  #     route-map correct_src permit 1
  #       match ip address prefix-list loopbacks_ips
  #       set src 10.0.0.99
  #     ip protocol bgp route-map correct_src
  #   '';
  # };
}
