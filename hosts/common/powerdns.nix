# PowerDNS recursor running on nixos-firewall.
# Every host in infra.franta.us resolves through this daemon.
rec {
  ipv4 = "10.0.10.1";
  ipv6 = "2600:1702:6630:3fe0:10:0:10:1";
  resolvers = [
    ipv4
    ipv6
  ];

  # Upstream resolvers for the PowerDNS recursor's root forward zone.
  upstream = [
    "1.1.1.1"
    "1.0.0.1"
    "2606:4700:4700::1111"
    "2606:4700:4700::1001"
  ];
}
