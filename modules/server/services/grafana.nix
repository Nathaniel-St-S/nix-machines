_: {
  local.modules.grafana.system =
    { inputs, config, ... }:
    {
      systemd.services.grafana.unitConfig.OnFailure = "notify-email@grafana.service";

      networking.firewall.allowedTCPPorts = [ 3001 ];

      age.secrets = {
        grafana-secret-key = {
          file = "${inputs.secrets}/server/grafana/secret_key.age";
          owner = "grafana";
          mode = "0400";
        };
        grafana-admin-password = {
          file = "${inputs.secrets}/server/grafana/admin_password.age";
          owner = "grafana";
          mode = "0400";
        };
        grafana-admin-user = {
          file = "${inputs.secrets}/server/grafana/admin_user.age";
          owner = "grafana";
          mode = "0400";
        };
        grafana-oauth-client-secret = {
          file = "${inputs.secrets}/server/authentik/applications/grafana/client-secret.age";
          owner = "grafana";
          mode = "0400";
        };
      };

      services = {
        grafana = {
          enable = true;
          settings = {
            server = {
              http_port = 3001;
              http_addr = "0.0.0.0";
              domain = "grafana.nscshomeserver.xyz";
              root_url = "https://grafana.nscshomeserver.xyz";
            };
            security = {
              secret_key = "$__file{${config.age.secrets.grafana-secret-key.path}}";
              admin_user = "$__file{${config.age.secrets.grafana-admin-user.path}}";
              admin_password = "$__file{${config.age.secrets.grafana-admin-password.path}}";
            };
            "auth.generic_oauth" = {
              enabled = true;
              name = "authentik";
              client_id = "dihHYxTm3RZ7W3M5ukY3e2c67q3UDH1KJfT3pCzD";
              client_secret = "$__file{${config.age.secrets.grafana-oauth-client-secret.path}}";
              scopes = "openid profile email groups";
              auth_url = "https://auth.nscshomeserver.xyz/application/o/authorize/";
              token_url = "https://auth.nscshomeserver.xyz/application/o/token/";
              api_url = "https://auth.nscshomeserver.xyz/application/o/userinfo/";
              role_attribute_path = "contains(groups, 'Grafana Admins') && 'Admin' || 'Viewer'";
              allow_sign_up = true;
              signout_redirect_url = "https://auth.nscshomeserver.xyz/application/o/grafana/end-session/";
            };
          };
          provision = {
            enable = true;
            datasources.settings.datasources = [
              {
                name = "Prometheus";
                type = "prometheus";
                url = "http://localhost:9091";
                isDefault = true;
              }
            ];
          };
        };

        cloudflared.tunnels.${config.my.cloudflaredTarget}.ingress = {
          "grafana.nscshomeserver.xyz" = "http://localhost:80";
        };

        nginx.virtualHosts."grafana.nscshomeserver.xyz" = {
          extraConfig = ''
            access_log /var/log/nginx/grafana-access.log;
          '';
          locations."/" = {
            proxyPass = "http://127.0.0.1:3001";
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
