_: {
  local.modules.nextcloud.system =
    {
      lib,
      inputs,
      config,
      pkgs,
      ...
    }:
    {
      environment.systemPackages = with pkgs; [ nextcloud35 ];

      # age.secrets.nextcloud-admin-password-file = {
      #   file = "${inputs.secrets}/server/nextcloud/admin-password-file.age";
      #   owner = "nextcloud";
      #   mode = "0400";
      # };
      #
      age.secrets.nextcloud-whiteboard-env = {
        file = "${inputs.secrets}/server/nextcloud/whiteboard-jwt.age";
        owner = "root";
        mode = "0400";
      };

      services = {
        nextcloud = {
          enable = true;
          hostName = "cloud.nscshomeserver.xyz";
          https = true;
          package = pkgs.nextcloud35;
          datadir = "/srv/media/nextcloud";
          database.createLocally = true;
          maxUploadSize = "16G";

          config = {
            dbtype = "pgsql";
            # adminpassFile = config.age.secrets.nextcloud-admin-password-file.path;
          };

          extraAppsEnable = true;
          extraApps = {
            user_oidc =
              let
                appName = "user_oidc";
                version = "v8.11.0";
              in
              pkgs.fetchNextcloudApp {
                url = "https://github.com/nextcloud-releases/${appName}/releases/download/${version}/${appName}-${version}.tar.gz";
                license = "agpl3Only";
                sha256 = "sha256-iHkgUEwvDg0FWr1mIl7ntm11b1D+Wjc5d51rLOEIYz8=";
              };

            integration_immich =
              let
                appName = "integration_immich";
                version = "v1.5.1";
              in
              pkgs.fetchNextcloudApp {
                url = "https://github.com/xXRoxXeRXx/${appName}/releases/download/${version}/${appName}.tar.gz";
                license = "agpl3Only";
                sha256 = "sha256-BRHNg/hFmFfB21M57yZqVd99+cJswwT4Gxug5JditG0=";
              };
          }
          // (with config.services.nextcloud.package.packages.apps; {
            inherit
              calendar
              contacts
              deck
              notes
              # news [TODO]: Add back when it's updated for nixpkgs
              collectives
              richdocuments
              whiteboard
              ;
          });

          settings = {
            trusted_proxies = [ "127.0.0.1" ];
            overwriteprotocol = "https";
            overwrite.cli.url = "https://cloud.nscshomeserver.xyz";
          };

          phpOptions = {
            "upload_max_filesize" = lib.mkForce "16G";
            "post_max_size" = lib.mkForce "16G";
            "memory_limit" = lib.mkForce "1G";
          };
        };

        cloudflared.tunnels.${config.my.cloudflaredTarget}.ingress = {
          "cloud.nscshomeserver.xyz" = "http://localhost:80";
        };

        nginx.virtualHosts.${config.services.nextcloud.hostName} = {
          forceSSL = lib.mkForce false;
          addSSL = lib.mkForce false;

          locations."/whiteboard/" = {
            proxyPass = "http://127.0.0.1:3002/";
            proxyWebsockets = true;
            extraConfig = ''
              proxy_set_header Host $host;
              proxy_set_header X-Real-IP $remote_addr;
              proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
              proxy_set_header X-Forwarded-Proto https;
            '';
          };

          extraConfig = ''
            access_log /var/log/nginx/nextcloud-access.log;
          '';
        };

        nextcloud-whiteboard-server = {
          enable = true;
          settings.NEXTCLOUD_URL = "https://cloud.nscshomeserver.xyz";
          secrets = [ config.age.secrets.nextcloud-whiteboard-env.path ];
        };

      };

      systemd = {

        tmpfiles.rules = [
          "d /srv/media/nextcloud 0750 nextcloud nextcloud -"
        ];

        services = {
          nextcloud.unitConfig.OnFailure = "notify-email@nextcloud.service";
          nextcloud-config-collabora =
            let
              inherit (config.services.nextcloud) occ;
              wopi_url = "http://[::1]:${toString config.services.collabora-online.port}";
              public_wopi_url = "https://collabora.nscshomeserver.xyz";
              wopi_allowlist = lib.concatStringsSep "," [
                "127.0.0.1"
                "::1"
              ];
            in
            {
              wantedBy = [ "multi-user.target" ];
              after = [
                "nextcloud-setup.service"
                "coolwsd.service"
              ];
              requires = [ "coolwsd.service" ];
              script = ''
                ${occ}/bin/nextcloud-occ config:app:set richdocuments wopi_url --value ${lib.escapeShellArg wopi_url}
                ${occ}/bin/nextcloud-occ config:app:set richdocuments public_wopi_url --value ${lib.escapeShellArg public_wopi_url}
                ${occ}/bin/nextcloud-occ config:app:set richdocuments wopi_allowlist --value ${lib.escapeShellArg wopi_allowlist}
                ${occ}/bin/nextcloud-occ richdocuments:setup
              '';
              serviceConfig.Type = "oneshot";
            };

          nextcloud-config-whiteboard = {
            wantedBy = [ "multi-user.target" ];
            after = [
              "nextcloud-setup.service"
              "nextcloud-whiteboard-server.service"
            ];
            requires = [ "nextcloud-whiteboard-server.service" ];
            script = ''
              JWT="$(sed -n 's/^JWT_SECRET_KEY=//p' ${config.age.secrets.nextcloud-whiteboard-env.path})"
              ${config.services.nextcloud.occ}/bin/nextcloud-occ config:app:set whiteboard collabBackendUrl --value "https://cloud.nscshomeserver.xyz/whiteboard/"
              ${config.services.nextcloud.occ}/bin/nextcloud-occ config:app:set whiteboard jwt_secret_key --value "$JWT"
            '';
            serviceConfig.Type = "oneshot";
          };
        };
      };
    };
}
