_: {
  local.modules.immich.system =
    { inputs, config, ... }:
    {
      systemd.tmpfiles.rules = [
        "d /srv/media/immich 0750 immich immich -"

        "a+ /srv/media/pictures - - - - group:immich:rx"
        "a+ /srv/media/videos - - - - group:immich:rx"
        "A+ /srv/media/pictures - - - - group:immich:rx"
        "A+ /srv/media/videos - - - - group:immich:rx"
      ];

      systemd.services.immich-server.unitConfig.OnFailure = "notify-email@immich-server.service";

      age.secrets.immich-oauth-client-secret = {
        file = "${inputs.secrets}/server/authentik/applications/immich/client-secret.age";
        owner = "immich";
        mode = "0400";
      };

      services = {
        immich = {
          enable = true;
          port = 2283;
          mediaLocation = "/srv/media/immich";
          settings = {
            server.externalDomain = "https://immich.nscshomeserver.xyz";
            oauth = {
              enabled = true;
              issuerUrl = "https://auth.nscshomeserver.xyz/application/o/immich/";
              clientId = "0VxWc5lb02frIAnY9TDdaTZUMroqPT6MK2L1mMSl";
              clientSecret._secret = config.age.secrets.immich-oauth-client-secret.path;
              scope = "openid email profile";
              buttonText = "Sign in with authentik";
              autoRegister = true;
              autoLaunch = false;
            };
          };
        };

        cloudflared.tunnels.${config.my.cloudflaredTarget}.ingress = {
          "immich.nscshomeserver.xyz" = "http://localhost:80";
        };

        nginx.virtualHosts."immich.nscshomeserver.xyz" = {
          extraConfig = ''
            access_log /var/log/nginx/immich-access.log;
            client_max_body_size 50000M;
          '';
          locations."/" = {
            proxyPass = "http://[::1]:2283";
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
