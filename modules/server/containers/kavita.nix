_: {
  local.modules.kavita.system =
    { config, ... }:
    {
      networking.firewall.allowedTCPPorts = [ 5000 ];

      systemd.tmpfiles.rules = [ "d /var/lib/kavita 0755 1000 1000 -" ];

      systemd.services."podman-kavita".unitConfig.OnFailure = "notify-email@podman-kavita.service";

      virtualisation.oci-containers.containers.kavita = {
        image = "docker.io/jvmilazz0/kavita@sha256:ca6af7a18d7124d014702983c2364e485294f808c1552e9555f2595b7cda7982";
        autoStart = true;

        ports = [
          "5000:5000"
        ];

        volumes = [
          "/var/lib/kavita:/kavita/config"
          "/srv/media/books:/books"
          "/srv/media/comics:/comics"
          "/srv/media/manga:/manga"
        ];

        environment = {
          TZ = "America/New_York";
        };

        extraOptions = [
          "--userns=keep-id"
        ];
      };

      services = {
        cloudflared.tunnels.${config.my.cloudflaredTarget}.ingress = {
          "kavita.nscshomeserver.xyz" = "http://localhost:80";
        };

        nginx.virtualHosts."kavita.nscshomeserver.xyz" = {
          extraConfig = ''
            access_log /var/log/nginx/kavita-access.log;
          '';
          locations."/" = {
            proxyPass = "http://127.0.0.1:5000";
            proxyWebsockets = true;
            extraConfig = ''
              proxy_set_header Host $host;
              proxy_set_header X-Real-IP $remote_addr;
              proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
              proxy_set_header X-Forwarded-Host $host;
              proxy_set_header X-Forwarded-Server $hostname;
              proxy_set_header X-Forwarded-Proto https;
            '';
          };
        };
      };
    };
}
