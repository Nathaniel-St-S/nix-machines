_: {
  local.modules.collabora-online.system =
    { config, ... }:
    {
      services = {
        collabora-online = {
          enable = true;
          port = 9980;
          settings = {
            ssl = {
              enable = false;
              termination = true;
            };
            net = {
              listen = "loopback";
              post_allow.host = [ "::1" ];
            };
            storage.wopi = {
              "@allow" = true;
              host = [ "cloud.nscshomeserver.xyz" ];
            };
            server_name = "collabora.nscshomeserver.xyz";
          };
        };

        cloudflared.tunnels.${config.my.cloudflaredTarget}.ingress = {
          "collabora.nscshomeserver.xyz" = "http://localhost:80";
        };

        nginx.virtualHosts."collabora.nscshomeserver.xyz" = {
          extraConfig = ''
            access_log /var/log/nginx/collabora-access.log;
          '';
          locations."/" = {
            proxyPass = "http://[::1]:9980";
            proxyWebsockets = true;
            extraConfig = ''
              proxy_set_header Host $host;
              proxy_set_header X-Real-IP $remote_addr;
              proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
              proxy_set_header X-Forwarded-Proto https;
            '';
          };
        };
      };
    };
}
