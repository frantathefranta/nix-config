{
  pkgs,
  inputs,
  lib,
  config,
  ...
}:
{
  imports = [
    inputs.hardware.nixosModules.common-cpu-amd
    inputs.hardware.nixosModules.common-pc-ssd
    # inputs.niri.nixosModules.niri
    # inputs.stylix.nixosModules.stylix
    ./services
    ./hardware-configuration.nix
    ./networking.nix

    ../common/global
    ../common/users/fbartik
    ../common/roles/workstation.nix

    # ../common/optional/niri.nix
    ../common/optional/kde.nix
    ../common/optional/fwupd.nix
    ../common/optional/secure-boot.nix
  ];
  # Keep KDE installed, but boot to SSH/multi-user; start the desktop on demand
  # with `systemctl start graphical.target`.
  systemd.defaultUnit = lib.mkForce "multi-user.target";
  boot = {
    plymouth.enable = false;
    lanzaboote = {
      # systemd < 263 limits measured-boot pcrlock to 4 generations.
      configurationLimit = 4;
      measuredBoot = {
        enable = true;
        # firmware (0), bootloader/stub/kernel/initrd/cmdline (4), Secure Boot (7)
        pcrs = [
          0
          4
          7
        ];
      };
      autoEnrollKeys = {
        enable = true;
        autoReboot = true;
      };
    };
  };

  # This host stays awake as a bastion.
  systemd.sleep.settings.Sleep = {
    AllowSuspend = "no";
    AllowHibernation = "no";
    AllowHybridSleep = "no";
    AllowSuspendThenHibernate = "no";
  };

  networking = {
    hostName = "lanthanum";
    domain = "infra.franta.us";
    useDHCP = false;
    nameservers = [ "10.0.10.1" ];
    domains.subDomains."${config.networking.hostName}.${config.networking.domain}" = {
      a.data = [ config.meta.ipam.host.ipv4 ];
      aaaa.data = [ "2600:1702:6630:3fed:${config.meta.ipam.host.ipv6Suffix}" ];
    };
    # hosts = {
    #   "10.254.0.63" = [
    #     "r2s"
    #     "r2s.infra.franta.us"
    #   ];
    # };
    hosts = {
      # BattleEye anticheat DNS blocking
      "0.0.0.0" = [
        "paradise-s1.battleye.com"
        "test-s1.battleye.com"
        "paradiseenhanced-s1.battleye.com"
      ];
    };
  };

  programs = {
    dconf.enable = true;
    steam = {
      enable = true;
      remotePlay.openFirewall = true;
      package = pkgs.steam.override {
        extraPkgs =
          pkgs: with pkgs; [
            xorg.libXcursor
            xorg.libXi
            xorg.libXinerama
            xorg.libXScrnSaver
            libpng
            libpulseaudio
            libvorbis
            stdenv.cc.cc.lib
            libkrb5
            keyutils
          ];
      };
    };
    gamescope = {
      enable = true;
      capSysNice = false;
    };
    pulseview.enable = true;
    flashrom.enable = true;
  };
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware = {
    graphics.enable = true;
    nvidia.modesetting.enable = true;
    nvidia.open = true;
    nvidia.powerManagement.enable = true;
    nvidia.nvidiaPersistenced = true;

    bluetooth = {
      enable = true;
      powerOnBoot = true;
    };
    enableAllFirmware = true;
    libftdi.enable = false;
    keyboard.qmk.enable = true;
  };
  meta.ipam.host = {
    ipv4 = "10.32.10.93";
    ipv6Suffix = "10:32:10:93";
  };

  environment.systemPackages = with pkgs; [
    nvme-cli
    vial
    via
    qmk
    gamescope
    # lattice-diamond
    #    libusb1
    #    libusb-compat-0_1
  ];
  services.udev.packages = with pkgs; [
    vial
    via
  ];
  fonts.packages = with pkgs; [
    etBembo
  ];

  # nixpkgs.overlays = [ inputs.nix-cachyos-kernel.overlays.pinned ];
  # boot.kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-latest-zen4;
  # Binary cache
  nix.settings.substituters = [ "https://attic.xuyh0120.win/lantian" ];
  nix.settings.trusted-public-keys = [ "lantian:EeAUQ+W+6r7EtwnmYjeVwx5kOGEBpjlBfPlzGlTNvHc=" ];
  system.stateVersion = "24.11";
}
