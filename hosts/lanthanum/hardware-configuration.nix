{ inputs, config, ... }:

{
  imports = [
    inputs.disko.nixosModules.disko
  ];

  # Bootloader is managed by lanzaboote (secure-boot.nix).
  boot = {
    loader = {
      efi.canTouchEfiVariables = true;
    };
    initrd.availableKernelModules = [
      "xhci_pci"
      "ahci"
      "nvme"
      "usbhid"
      "usb_storage"
      "sd_mod"
      "tpm_crb"
    ];
    initrd.luks.devices.root.crypttabExtraOpts = [ "tpm2-device=auto" ];
    kernelModules = [
      "uinput"
      "kvm-amd"
      "8852bu"
    ];
    # This fixed sleep and wake-up issues
    extraModprobeConfig = ''
      options nvidia_modeset vblank_sem_control=0 nvidia NVreg_PreserveVideoMemoryAllocations=1 NVreg_TemporaryFilePath=/var/tmp
    '';
    # Used to need this package for my Bluetooth/WiFi, not anymore with Cachy kernel (I think)
    # extraModulePackages = with config.boot.kernelPackages; [ rtl8852bu ];
    # clear /tmp on boot to get a stateless /tmp directory.
    tmp.cleanOnBoot = true;
    supportedFilesystems = [ "nfs" ];
    binfmt.emulatedSystems = [ "aarch64-linux" ];
  };
  nix.settings.extra-platforms = config.boot.binfmt.emulatedSystems;
  disko.devices = {
    disk = {
      main = {
        device = "/dev/disk/by-id/nvme-PCIe_SSD_25031320800278";
        type = "disk";
        content = {
          type = "gpt";
          partitions = {
            ESP = {
              priority = 1;
              name = "ESP";
              start = "1M";
              end = "1001M";
              type = "EF00";
              content = {
                type = "filesystem";
                format = "vfat";
                mountpoint = "/boot";
                mountOptions = [ "umask=0077" ];
              };
            };
            root = {
              size = "100%";
              content = {
                type = "luks";
                name = "root";
                # Uploaded by nixos-anywhere via --disk-encryption-keys.
                passwordFile = "/tmp/disk.key";
                settings.allowDiscards = true;
                content = {
                  type = "filesystem";
                  format = "btrfs";
                  extraArgs = [ "-f" ];
                  mountpoint = "/";
                  mountOptions = [
                    "compress=zstd"
                    "noatime"
                  ];
                };
              };
            };
          };
        };
      };
      secondary = {

        device = "/dev/disk/by-id/nvme-Dell_Express_Flash_NVMe_P4510_4TB_SFF_PHLJ030201EM4P0DGN";
        type = "disk";
        content = {
          type = "gpt";
          partitions = {
            root = {
              size = "100%";
              content = {
                type = "filesystem";
                format = "ext4";
                mountpoint = "/nvme";
              };
            };
          };
        };
      };
    };
  };
  fileSystems."/mnt/music" = {
    # TODO: This should probably be a global optional option
    device = "actinium-nfs.infra.franta.us:/emc1/music";
    fsType = "nfs";
    options = [
      "x-systemd.automount"
      "noauto"
    ];
  };

  nixpkgs.hostPlatform = "x86_64-linux";
}
