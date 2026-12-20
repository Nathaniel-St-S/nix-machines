_: {
  local.modules.navidrome.system =
    { config, ... }:
    {
      systemd.tmpfiles.rules = [ "d /var/lib/navidrome 0755 ${config.my.username} users -" ];

      systemd.services."podman-navidrome".unitConfig.OnFailure = "notify-email@podman-navidrome.service";

      virtualisation.oci-containers.containers.navidrome = {
        image = "deluan/navidrome:0.62.0";
        autoStart = true;
        ports = [ "4533:4533" ];
        volumes = [
          "/srv/media/music:/music:ro"
          "/var/lib/navidrome:/data"
        ];
        environment = {
          ND_MUSICFOLDER = "/music";
          ND_DATAFOLDER = "/data";
          ND_SCANSCHEDULE = "1h";
          ND_LOGLEVEL = "info";
          TZ = "America/New_York";
          ND_EXTAUTH_USERHEADER = "Remote-User";
          ND_EXTAUTH_TRUSTEDSOURCES = "127.0.0.0/8,10.88.0.0/16";
          ND_EXTAUTH_LOGOUTURL = "https://auth.nscshomeserver.xyz/if/session-end/authentik/";
          ND_ENABLEUSEREDITING = "false";
        };
      };
    };
}
