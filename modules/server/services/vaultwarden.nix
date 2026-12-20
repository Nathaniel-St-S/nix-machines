_: {
  local.modules.vaultwarden.system =
    { config, ... }:
    {
      systemd.tmpfiles.rules = [
        "d /var/backup/vaultwarden 0700 vaultwarden vaultwarden -"
      ];

      systemd.services.vaultwarden.unitConfig.OnFailure = "notify-email@vaultwarden.service";

      services = {
        vaultwarden = {
          enable = true;
          dbBackend = "sqlite";
          backupDir = "/var/backup/vaultwarden";

          # uncomment to get /admin and SMTP secrets out of /nix/store
          # environmentFile = "/path/to/vaultwarden.env";

          config = {
            DOMAIN = "https://vault.nscshomeserver.xyz";
            SIGNUPS_ALLOWED = false;

            ROCKET_ADDRESS = "127.0.0.1";
            ROCKET_PORT = 8222;
            ROCKET_LOG = "critical";

            IP_HEADER = "CF-Connecting-IP";
          };
        };

        cloudflared.tunnels.${config.my.cloudflaredTarget}.ingress = {
          "vault.nscshomeserver.xyz" = "http://localhost:80";
        };

        nginx.virtualHosts."vault.nscshomeserver.xyz" = {
          extraConfig = ''
            access_log /var/log/nginx/vaultwarden-access.log;
            client_max_body_size 128M;
          '';
          locations."/" = {
            proxyPass = "http://127.0.0.1:${toString config.services.vaultwarden.config.ROCKET_PORT}";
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
