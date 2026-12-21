{
  pkgs,
  ...
}: let
  piWebAccess = pkgs.buildPiPackage {
    pname = "pi-web-access";
    version = "0.49.0";
    src = pkgs.fetchFromGitHub {
      owner = "nicobailon";
      repo = "pi-web-access";
      rev = "33ee3567650038168ddca0ecaa42e8177eaec29a";
      hash = "sha256-9ObBLnQFzfvq/3s27RGeW+VXwaK5x5Sz9wI8ihLWpRw=";
    };
    npmDepsHash = "sha256-bCid9XsV6l2JWU/qFBK93tm+EvizjQzADGVMssVUnS4=";
  };
in {
  programs.pi-coding-agent.settings.packages = [piWebAccess];
}
