{ pkgs, ... }:
let
  version = "2.16.0";
  rpivTodo = pkgs.buildPiPackage {
    pname = "rpiv-todo";
    inherit version;
    src = pkgs.fetchzip {
      url = "https://registry.npmjs.org/@juicesharp/rpiv-todo/-/rpiv-todo-${version}.tgz";
      hash = "sha256-x7XdMCJTir4vIf1WbQfkRXKpmsyn+CisTq6BB/mrbNk=";
    };
    prePatch = ''
      ${pkgs.lib.getExe pkgs.jq} 'del(.devDependencies)' package.json > package.json.tmp
      mv package.json.tmp package.json
      cp ${./locks/rpiv-todo.json} package-lock.json
    '';
    npmInstallFlags = [
      "--omit=dev"
      "--omit=peer"
      "--legacy-peer-deps"
    ];
    npmDepsHash = "sha256-OJMD5eCe6RzkPx97oxv0zfrN9SsQ9nVCQ9tePpdvnwQ=";
  };
in
{
  programs.pi-coding-agent.settings.packages = [ rpivTodo ];
}
