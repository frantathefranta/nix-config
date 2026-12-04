{
  imports = [
    ./global
    ./ai
    ./features/kubectl
    ./features/productivity
    ./features/editor
  ];
  services.ai.workModel = null;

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
