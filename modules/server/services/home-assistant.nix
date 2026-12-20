_: {
  local.modules.home-assistant.system =
    {
      inputs,
      config,
      pkgs,
      ...
    }:
    {
      age.secrets.hass-secrets = {
        file = "${inputs.secrets}/server/home-assistant/secrets.age";
        path = "/var/lib/hass/secrets.yaml";
        owner = "hass";
        group = "hass";
        mode = "400";
      };

      systemd.services.home-assistant.unitConfig.OnFailure = "notify-email@home-assistant.service";

      services = {
        home-assistant = {
          enable = true;
          extraComponents = [
            "default_config"
            "met"
            "esphome"
            "honeywell"
          ];
          customComponents = with pkgs.home-assistant-custom-components; [
            auth_oidc
          ];
          config = {
            homeassistant = {
              name = "Home";
              latitude = "!secret latitude";
              longitude = "!secret longitude";
              unit_system = "metric";
              time_zone = "America/New_York";
            };
            http = {
              server_host = "127.0.0.1";
              server_port = 8123;
              use_x_forwarded_for = true;
              trusted_proxies = [ "127.0.0.1" ];
            };
            auth_oidc = {
              client_id = "Svu8aMBK6KODPNOp3tfv7FwsHlCoS52gneo5URFp";
              client_secret = "!secret hass_oidc_client_secret";
              discovery_url = "https://auth.nscshomeserver.xyz/application/o/home-assistant/.well-known/openid-configuration";
              display_name = "Authentik";
            };
          };
        };

        cloudflared.tunnels.${config.my.cloudflaredTarget}.ingress = {
          "hass.nscshomeserver.xyz" = "http://localhost:80";
        };

        nginx.virtualHosts."hass.nscshomeserver.xyz" = {
          extraConfig = ''
            access_log /var/log/nginx/hass-access.log;
          '';
          locations."/" = {
            proxyPass = "http://127.0.0.1:8123";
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
