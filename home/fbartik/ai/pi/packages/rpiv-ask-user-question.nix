{ pkgs, ... }:
let
  version = "2.16.0";
  rpivAskUserQuestion = pkgs.buildPiPackage {
    pname = "rpiv-ask-user-question";
    inherit version;
    src = pkgs.fetchzip {
      url = "https://registry.npmjs.org/@juicesharp/rpiv-ask-user-question/-/rpiv-ask-user-question-${version}.tgz";
      hash = "sha256-Oo/QNpfqA8GfKWUApwZkidrvC4VOzzPp0eQRgGIzQak=";
    };
    prePatch = ''
      ${pkgs.lib.getExe pkgs.jq} 'del(.devDependencies)' package.json > package.json.tmp
      mv package.json.tmp package.json
      cp ${./locks/rpiv-ask-user-question.json} package-lock.json
    '';
    npmInstallFlags = [
      "--omit=dev"
      "--omit=peer"
      "--legacy-peer-deps"
    ];
    npmDepsHash = "sha256-P5cHnuQkRYPy0mfQoMl4Qs80LGLf4okXwq5Yp2a8mEc=";
  };
in
{
  programs.pi-coding-agent.settings.packages = [ rpivAskUserQuestion ];
}
