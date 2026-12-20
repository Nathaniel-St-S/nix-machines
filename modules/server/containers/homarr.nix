_: {
  local.modules.homarr.system = {
    systemd.services."podman-homarr".unitConfig.OnFailure = "notify-email@podman-homarr.service";

    systemd.tmpfiles.rules = [
      "d /var/lib/homarr/appdata 0755 1000 1000 -"
    ];

    virtualisation.oci-containers.containers.homarr = {
      image = "ghcr.io/homarr-labs/homarr:latest";
      autoStart = true;
      ports = [ "7575:7575" ];
      volumes = [
        "/var/lib/homarr/appdata:/appdata"
      ];
      environment = {
        TZ = "America/New_York";
        SECRET_ENCRYPTION_KEY = "9cc264f1cd1690f396938a416bd31b4205561e57b7f4b33fcfaab8a3d598905c";
        PUID = "1000";
        PGID = "1000";
      };
    };
  };
}
