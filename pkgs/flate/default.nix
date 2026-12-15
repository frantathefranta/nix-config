{
  lib,
  buildGo127Module,
  fetchFromGitHub,
  git,
  nix-update-script,
}:

buildGo127Module (finalAttrs: {
  pname = "flate";
  version = "0.8.2";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "home-operations";
    repo = "flate";
    tag = "v${finalAttrs.version}";
    # Flate keys its persistent render cache on Go's VCS build metadata.
    leaveDotGit = true;
    hash = "sha256-Jq8uxV27i+cVyrggrV2LXbH8TGcPHV507A9W1iVTdAU=";
  };

  vendorHash = "sha256-D9YXzrOkcdam4qG6uiYOoPMGHj1ZD08ST49OiguObkU=";
  subPackages = [ "cmd/flate" ];

  nativeBuildInputs = [ git ];
  preBuild = ''
    # fetchgit strips the index; restore it without touching the worktree.
    git reset --mixed HEAD
    # buildGoModule adds vendor/ after checkout; Go must see a clean tree.
    printf '\n/vendor/\n' >> .git/info/exclude
    export GOFLAGS="$GOFLAGS -buildvcs=true"
  '';

  ldflags = [
    "-s"
    "-w"
    "-X=main.version=${finalAttrs.version}"
  ];

  # Run the CLI entry point and render-cache unit tests here. The full
  # 0.8.2 suite has unrelated SSH and loader fixture failures on macOS.
  checkPhase = ''
    runHook preCheck
    export HOME="$TMPDIR/home"
    mkdir -p "$HOME"
    export GOFLAGS="''${GOFLAGS//-trimpath/}"
    go test -p "$NIX_BUILD_CORES" -vet=off ./cmd/flate ./internal/engine/source/cache
    runHook postCheck
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    buildInfo=$(go version -m "$out/bin/flate")
    grep -F "vcs.revision=$(git rev-parse HEAD)" <<< "$buildInfo"
    grep -F 'vcs.modified=false' <<< "$buildInfo"
    runHook postInstallCheck
  '';

  passthru.updateScript = nix-update-script {
    extraArgs = [ "--flake" ];
  };

  meta = {
    description = "A Flux resource validator and inflator";
    homepage = "https://github.com/home-operations/flate";
    changelog = "https://github.com/home-operations/flate/blob/${finalAttrs.src.rev}/CHANGELOG.md";
    license = lib.licenses.agpl3Only;
    maintainers = with lib.maintainers; [ frantathefranta ];
    mainProgram = "flate";
  };
})
