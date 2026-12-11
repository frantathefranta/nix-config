# Home Assistant Container on neon

The native Home Assistant configuration has been retired. This deployment does
not delete `/var/lib/hass` or the old `hass` database.

Onboard directly at <http://10.0.20.30:8123> on VLAN 20. In **Settings → System
→ Network → HTTP server**, enable **Trust X-Forwarded-For** and add `127.0.0.1`
to **Trusted proxies**. Restart Home Assistant if prompted.

Review `just update-dns` before applying LAN DNS with `just update-dns-doit`.

### WAN HTTPS staging

Deploy Neon first, then `nixos-firewall`. Leave public DNS unpublished until
both paths pass. Deploying the firewall exposes the service even before DNS
publication. Once both certificates are ready, test from outside the LAN
(`WAN_IPV4` is the firewall's public IPv4):

```sh
name=hass.infra.franta.us
curl -4 --resolve "$name:443:$WAN_IPV4" "https://$name/"
curl -6 --resolve "$name:443:[2600:1702:6630:3fe1:10:0:20:30]" "https://$name/"
```

Home Assistant defaults to SQLite. To switch to PostgreSQL, open the generated
configuration on Neon after the first start:

```sh
sudoedit "$(sudo podman volume inspect --format '{{.Mountpoint}}' home-assistant)/configuration.yaml"
```

Add this top-level entry, then run `sudo systemctl restart podman-home-assistant`:

```yaml
recorder:
  db_url: "postgresql://homeassistant@/homeassistant?host=/run/postgresql"
```

Recorder history collected in SQLite before the switch is not migrated.

Check the pod with `systemctl status home-assistant-pod` and the application
with `journalctl -u podman-home-assistant -b`. If VLAN 20's IPv6 prefix
changes, update the pod address, Caddy bind, DNS record, and WAN forwarding rule.

## PostgreSQL backup

Keep the Garage endpoint on the trusted network. Back up Home Assistant's
`/config` volume separately.

Before deploying Neon:

1. Review `just tofu garage plan` and run `just tofu garage apply` to create the
   `neon-homeassistant-backup` bucket and its scoped key.
2. Retrieve the key from the sensitive `access_keys` OpenTofu output (see
   [`terraform/garage/README.md`](../../../../terraform/garage/README.md)). Use
   `sops hosts/neon/secrets.yaml` to add these entries, with the real values:

   ```yaml
   homeassistant-backup:
     s3-env: |
       AWS_ACCESS_KEY_ID=...
       AWS_SECRET_ACCESS_KEY=...
     restic-password: "..."
   ```

   Generate a strong, unique repository password and keep a recovery copy in
   1Password. Do not put the plaintext credentials in Git.

After deploying, run the dump and check that the upload also finishes:

```sh
sudo systemctl start postgresqlBackup-homeassistant.service
sudo journalctl -f -u postgresqlBackup-homeassistant.service -u restic-backups-homeassistant-postgresql.service
sudo restic-homeassistant-postgresql snapshots
```

If Garage was unreachable, retry the upload without dumping again with
`sudo systemctl start restic-backups-homeassistant-postgresql.service`.
To test recovery, fetch a snapshot from Garage and import it into an **isolated,
disposable** PostgreSQL instance with the `homeassistant` role already created.
The dump creates the `homeassistant` database; do not load it into the live instance.

```sh
umask 077
sudo restic-homeassistant-postgresql dump latest /var/backup/postgresql/homeassistant.sql.gz > homeassistant.sql.gz
# With psql pointed at the disposable instance as its PostgreSQL superuser:
set -o pipefail
zcat < homeassistant.sql.gz | psql -X -v ON_ERROR_STOP=1 -d postgres
```

## MQTT

Old broker data is not imported. Add the MQTT integration in Home Assistant
with broker `127.0.0.1` and port `1883`. Do not expose MQTT to untrusted networks.

## go2rtc

For Home Assistant's external go2rtc integration, use `http://127.0.0.1:1984`.
The pod must be able to reach the camera addresses on VLAN 50.

Before deploying, run `sudo podman volume create --ignore go2rtc` on neon.
Use `sudo podman volume inspect --format '{{.Mountpoint}}' go2rtc` to find
the directory and place your writable `go2rtc.yaml` there. The image reads it
at `/config/go2rtc.yaml`. Copy any HomeKit pairings you want to keep from
`/var/lib/private/go2rtc/state.yaml`.

## Matter

In the new Home Assistant instance, add the Matter integration, select the
existing-server option, and enter `ws://127.0.0.1:5580/ws`. The native server's
fabric is not imported.

Commission with the phone, Matter device (for Wi-Fi), and Thread border router
(for Thread) on VLAN 20. This setup requires local IPv6 multicast and, for
Thread, a reachable border router advertising the Thread routes. Use the
Companion app for commissioning. Upstream does not officially support the
standalone container setup.

Check `journalctl -u podman-matter-server -b` if the integration cannot
connect. For Thread routing, check `sudo podman exec home-assistant ip -6
route show proto ra`; expect a route for the Thread prefix via the border
router. Confirm operation by commissioning a device and controlling it from HA.
