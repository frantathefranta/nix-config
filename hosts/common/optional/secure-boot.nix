# Manual steps:
# 1. bootctl status
# 2. Make sure you have BIOS password and disk encryption
# 3. sbctl create-keys
# 4. Put secure boot into setup mode
# 5. sbctl enroll-keys --microsoft
# 6. Enable secure boot
# 7. TPM2/LUKS unlock (preferred: lanzaboote measuredBoot + systemd-pcrlock):
#    boot.lanzaboote.measuredBoot.enable = true; pcrs = [ 0 4 7 ];
#    After booting the new generation, verify `systemctl is-active systemd-pcrlock-make-policy`,
#    then enroll with:
#      systemd-cryptenroll --tpm2-device=auto --tpm2-pcrlock=/var/lib/systemd/pcrlock.json --wipe-slot=tpm2 <DEVICE>
#    Without pcrlock, use --tpm2-pcrs=0+2+7+15:sha256=0000000000000000000000000000000000000000000000000000000000000000
#    plus crypttab option tpm2-measure-pcr=yes and root mounted via /dev/mapper/*.
#    Avoid PCR 12/13/14 (cmdline/generation churn; no useful protection).
{
  pkgs,
  inputs,
  lib,
  config,
  ...
}:
{
  imports = [
    inputs.lanzaboote.nixosModules.lanzaboote
  ];

  boot = {
    loader.systemd-boot.enable = lib.mkForce false;
    lanzaboote = {
      enable = true;
      pkiBundle = "/var/lib/sbctl";
      autoGenerateKeys.enable = true;
      # autoEnrollKeys = {
      #   enable = true;
      #   autoReboot = true;
      # };
    };
  };

  environment.systemPackages = [ pkgs.sbctl ];
  # environment.persistence = {
  #   "/persist".directories = [{directory = "/var/lib/sbctl";}];
  # };

  /* fwupd's compiled-in EFI_APP_LOCATION defaults to the read-only
     fwupd-efi store path, but lanzaboote's fwupd-efi.service signs the
     binary into /run/fwupd-efi and (in fwupd < 2.1.6) relied on the
     FWUPD_EFIAPPDIR env var to point fwupd there. That env var was removed
     upstream, so we now have to bake /run/fwupd-efi in at build time via
     the efi_app_location meson option instead. */
  services.fwupd.package = lib.mkIf config.services.fwupd.enable (
    pkgs.fwupd.overrideAttrs (old: {
      mesonFlags = map (
        flag: if lib.hasPrefix "-Defi_app_location=" flag then "-Defi_app_location=/run/fwupd-efi" else flag
      ) old.mesonFlags;
    })
  );
}
