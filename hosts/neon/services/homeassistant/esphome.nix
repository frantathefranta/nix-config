{ config, ... }:
{
  virtualisation.quadlet.containers.podman-esphome = {
    autoStart = false; # Started by the pod.
    containerConfig = {
      name = "esphome";
      pod = config.virtualisation.quadlet.pods.home-assistant.ref;
      image = "ghcr.io/esphome/esphome:2026.11.3";
      exec = [
        "dashboard"
        "/config"
        "--host"
        "127.0.0.1"
      ];
      environments.TZ = config.time.timeZone;
      volumes = [ "esphome:/config" ];
    };
  };
}
