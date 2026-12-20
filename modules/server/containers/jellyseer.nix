_: {
  local.modules.jellyseer.system = {
    systemd.tmpfiles.rules = [ "d /var/lib/jellyseerr 0755 1000 1000 -" ];

    systemd.services."podman-jellyseerr".unitConfig.OnFailure =
      "notify-email@podman-jellyseerr.service";

    virtualisation.oci-containers.containers.jellyseerr = {
      image = "fallenbagel/jellyseerr:latest";
      autoStart = true;

      ports = [
        "5055:5055"
      ];

      volumes = [
        "/var/lib/jellyseerr:/app/config"
      ];

      environment = {
        LOG_LEVEL = "info";
      };
    };
  };
}
