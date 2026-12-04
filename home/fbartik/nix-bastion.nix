{ pkgs, ... }:
{
  imports = [
    ./global
    ./features/kubectl
    ./features/productivity
    ./features/editor
  ];
  home.packages = with pkgs; [
    # Binary only; the managed Herdr configuration stays off the bastion.
    herdr
  ];
  programs.irssi = {
    enable = true;
    networks = {
      "hackint" = {
        server = {
          address = "irc.hackint.org";
          port = 6697;
        };
        nick = "franta";
      };
    };
  };
  programs.git.settings.commit.gpgSign = false;
}
