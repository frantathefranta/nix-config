{ pkgs, ... }:
let
  version = "0.3.0";
  piMemory = pkgs.buildPiPackage {
    pname = "pi-memory";
    inherit version;
    src = pkgs.fetchzip {
      url = "https://registry.npmjs.org/@josephakern/pi-memory/-/pi-memory-${version}.tgz";
      hash = "sha256-ErQMfmsNy1zOs+5l2icZGExpkfK0yH4ZXYVlDy0xhOQ=";
    };
    dontNpmInstall = true;
  };
in
{
  programs.pi-coding-agent.settings.packages = [ piMemory ];
}
