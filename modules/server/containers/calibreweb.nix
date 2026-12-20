_: {
  local.modules.calibreweb.system =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [ calibre ];
      systemd.tmpfiles.rules = [
        "d /var/lib/calibre-web/config 0775 1000 1000 -"
        "a+ /var/lib/calibre-web/config - - - - group:portal:rwx"
        "A+ /var/lib/calibre-web/config - - - - group:portal:rwx"
      ];
      systemd.services."podman-calibre-web".unitConfig.OnFailure =
        "notify-email@podman-calibre-web.service";
      virtualisation.oci-containers.containers.calibre-web = {
        image = "lscr.io/linuxserver/calibre-web:latest";
        autoStart = true;
        ports = [ "8083:8083" ];
        volumes = [
          "/var/lib/calibre-web/config:/config"
          "/srv/media/books:/books:ro"
        ];
        environment = {
          TZ = "America/New_York";
          PUID = "1000";
          PGID = "1000";
        };
      };
    };
}
