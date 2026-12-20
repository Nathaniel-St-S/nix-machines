{ inputs, ... }: {
  local.modules.authentik.system =
    { config, ... }:
    {
      imports = [ inputs.authentik-nix.nixosModules.default ];

      age.secrets."server/authentik/env.age" = {
        file = "${inputs.secrets}/server/authentik/env.age";
        group = "authentik";
        mode = "0400";
      };

      services = {
        postgresql = {
          enable = true;
          ensureDatabases = [ "authentik" ];
          ensureUsers = [
            {
              name = "authentik";
              ensureDBOwnership = true;
            }
          ];
        };

        redis.servers.authentik = {
          enable = true;
          port = 6390;
        };

        authentik = {
          enable = true;
          environmentFile = config.age.secrets."server/authentik/env.age".path;
          nginx = {
            enable = false;
            enableACME = false;
            host = "auth.nscshomeserver.xyz";
          };
          settings = {
            disable_startup_analytics = true;
            avatars = "initials";
            email.host = "";
            listen.trusted_proxy_cidrs = [
              "127.0.0.1/32"
              "::1/128"
            ];
            redis.port = 6390;
            ldap.task_timeout_hours = 4;
            ldap.page_size = 50;
          };
        };

        cloudflared.tunnels.${config.my.cloudflaredTarget}.ingress = {
          "nscshomeserver.xyz" = "http://localhost:80";
          "auth.nscshomeserver.xyz" = "http://localhost:80";
        };

        nginx = {
          virtualHosts."nscshomeserver.xyz" = {
            extraConfig = ''
              access_log /var/log/nginx/root-access.log;
            '';
            locations."/" = {
              return = "302 https://auth.nscshomeserver.xyz/";
            };
          };

          virtualHosts."auth.nscshomeserver.xyz" = {
            extraConfig = ''
              access_log /var/log/nginx/auth-access.log;
            '';
            locations."/" = {
              proxyPass = "http://127.0.0.1:9000";
              recommendedProxySettings = false;
              extraConfig = ''
                proxy_set_header Host "auth.nscshomeserver.xyz";
                proxy_set_header X-Forwarded-Proto "https";
                proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
                proxy_http_version 1.1;
                proxy_set_header Upgrade $http_upgrade;
                proxy_set_header Connection "upgrade";
              '';
            };
          };
        };
      };
    };
}
