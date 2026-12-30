{ config, ... }:
{
  security.pam = {
    # U2F token disabled for now; re-enable when the token is back.
    u2f.enable = false;
    services.kde = {
      u2fAuth = false;
    };
    services.hyprlock = {
      u2fAuth = false;
    };
  };
  sops.secrets."u2f_keys" = {
    sopsFile = ../secrets.yaml;
    # If the file is not world-readable, kscreenlocker will not trigger the pam_u2f module
    mode = "0644";
  };
}
