{ config, ... }:
{
  services.postgresqlBackup = {
    enable = true;
    databases = [ "homeassistant" ];
  };

  # Upload only when the local dump succeeds; an S3 failure leaves it intact.
  systemd.services.postgresqlBackup-homeassistant.unitConfig.OnSuccess =
    "restic-backups-homeassistant-postgresql.service";
  systemd.timers.postgresqlBackup-homeassistant.timerConfig.Persistent = true;

  sops.secrets = {
    "homeassistant-backup/s3-env".sopsFile = ../../secrets.yaml;
    "homeassistant-backup/restic-password".sopsFile = ../../secrets.yaml;
  };

  services.restic.backups.homeassistant-postgresql = {
    repository = "s3:http://ytterbium.infra.franta.us:3900/neon-homeassistant-backup";
    environmentFile = config.sops.secrets."homeassistant-backup/s3-env".path;
    passwordFile = config.sops.secrets."homeassistant-backup/restic-password".path;
    extraOptions = [
      "s3.region=garage"
      "s3.bucket-lookup=path"
    ];
    paths = [ "${config.services.postgresqlBackup.location}/homeassistant.sql.gz" ];
    initialize = true;
    timerConfig = null;
    pruneOpts = [
      "--keep-daily 7"
      "--keep-weekly 4"
      "--keep-monthly 6"
    ];
  };
}
