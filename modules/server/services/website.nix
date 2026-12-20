_: {
  local.modules.website.system =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      username = config.my.username;
      cfg = config.services.portal;

      pythonEnv = pkgs.python3.withPackages (
        ps: with ps; [
          fastapi
          uvicorn
          httpx
          pyjwt
          ldap3
        ]
      );

      backendSrc = "/srv/portal/backend";
    in
    {
      options.services.portal = {
        enable = lib.mkEnableOption "home portal";

        domain = lib.mkOption { type = lib.types.str; };
        staticDir = lib.mkOption { type = lib.types.path; };
        backendPort = lib.mkOption {
          type = lib.types.int;
          default = 8001;
        };

        ldapHost = lib.mkOption {
          type = lib.types.str;
          default = "127.0.0.1";
        };
        ldapPort = lib.mkOption {
          type = lib.types.int;
          default = 3890;
        };
        ldapsPort = lib.mkOption {
          type = lib.types.int;
          default = 6360;
        };
        ldapBaseDn = lib.mkOption {
          type = lib.types.str;
          default = "dc=home,dc=server";
        };
        lldapUrl = lib.mkOption {
          type = lib.types.str;
          default = "http://127.0.0.1:17170";
        };
        lldapAdminPasswordFile = lib.mkOption {
          type = lib.types.path;
        };

        jellyfinUrl = lib.mkOption {
          type = lib.types.str;
          default = "http://localhost:8096";
        };
        calibrewebUrl = lib.mkOption {
          type = lib.types.str;
          default = "http://localhost:8083";
        };
        calibrewebDbPath = lib.mkOption {
          type = lib.types.str;
          default = "/var/lib/calibre-web/config/app.db";
        };
        navidromeUrl = lib.mkOption {
          type = lib.types.str;
          default = "http://localhost:4533";
        };

        secretKeyFile = lib.mkOption { type = lib.types.path; };
        jellyfinApiKeyFile = lib.mkOption { type = lib.types.path; };
        navidromeAdminPasswordFile = lib.mkOption { type = lib.types.path; };
        navidromeAdminUser = lib.mkOption {
          type = lib.types.str;
          default = "admin";
        };

        allowedEmailsFile = lib.mkOption {
          type = lib.types.nullOr lib.types.path;
          default = null;
        };
      };

      config = lib.mkIf cfg.enable {

        systemd.tmpfiles.rules = [
          "d /var/lib/portal 0750 portal portal -"
          "d /srv/portal 0775 ${username} admins -"
          "a+ /srv/portal - - - - group:admins:rwx"
          "A+ /srv/portal - - - - group:admins:rwx"
        ];

        users.users.portal = {
          isSystemUser = true;
          group = "portal";
          home = "/var/lib/portal";
        };
        users.groups.portal = { };

        systemd.services.portal-backend = {
          description = "Home Portal Backend";
          after = [
            "network.target"
            "lldap.service"
          ];
          wants = [ "lldap.service" ];
          wantedBy = [ "multi-user.target" ];

          serviceConfig = {
            Type = "simple";
            User = "portal";
            Group = "portal";
            WorkingDirectory = "${backendSrc}";
            ExecStartPre = "${pythonEnv}/bin/python ${backendSrc}/checks.py";
            ExecStart = "${pythonEnv}/bin/uvicorn main:app --host 127.0.0.1 --port ${toString cfg.backendPort}";
            Restart = "on-failure";
            RestartSec = "5s";
            PrivateTmp = true;
            ProtectSystem = "strict";
            ProtectHome = true;
            ReadWritePaths = [
              "/var/lib/portal"
              "/var/lib/calibre-web/config"
            ];
            NoNewPrivileges = true;
          };

          environment = {
            PYTHONUNBUFFERED = "1";

            LDAP_HOST = cfg.ldapHost;
            LDAP_PORT = toString cfg.ldapPort;
            LDAPS_PORT = toString cfg.ldapsPort;
            LDAP_BASE_DN = cfg.ldapBaseDn;
            LLDAP_URL = cfg.lldapUrl;
            LLDAP_ADMIN_PASSWORD_FILE = cfg.lldapAdminPasswordFile;

            JELLYFIN_URL = cfg.jellyfinUrl;
            CALIBREWEB_URL = cfg.calibrewebUrl;
            CALIBREWEB_DB_PATH = cfg.calibrewebDbPath;
            NAVIDROME_URL = cfg.navidromeUrl;
            NAVIDROME_ADMIN_USER = cfg.navidromeAdminUser;
            DB_PATH = "/var/lib/portal/portal.db";
            STATIC_DIR = cfg.staticDir;
            PORTAL_DOMAIN = cfg.domain;

            SECRET_KEY_FILE = cfg.secretKeyFile;
            JELLYFIN_API_KEY_FILE = cfg.jellyfinApiKeyFile;
            NAVIDROME_ADMIN_PASS_FILE = cfg.navidromeAdminPasswordFile;
          }
          // lib.optionalAttrs (cfg.allowedEmailsFile != null) {
            ALLOWED_EMAILS_FILE = cfg.allowedEmailsFile;
          };
        };

        services.nginx = {
          enable = true;
          recommendedProxySettings = true;
          recommendedGzipSettings = true;
          virtualHosts."${cfg.domain}" = {
            extraConfig = ''
              location = /_auth {
                internal;
                proxy_pass http://127.0.0.1:${toString cfg.backendPort}/api/auth;
                proxy_pass_request_body off;
                proxy_set_header Content-Length "";
                proxy_set_header Cookie $http_cookie;
              }

              location @portal_login {
                return 302 /?redirect=$request_uri;
              }

              location / {
                root ${cfg.staticDir};
                try_files $uri $uri/ /index.html;
              }

              location /api/ {
                proxy_pass http://127.0.0.1:${toString cfg.backendPort}/api/;
                proxy_set_header Cookie $http_cookie;
              }

              location /launch/ {
                proxy_pass http://127.0.0.1:${toString cfg.backendPort}/launch/;
                proxy_set_header Cookie $http_cookie;
              }

              location /jellyfin/ {
                auth_request /_auth;
                auth_request_set $auth_user $upstream_http_x_remote_user;
                error_page 401 = @portal_login;
                proxy_pass http://127.0.0.1:8096/jellyfin/;
                proxy_set_header Host $host;
                proxy_set_header Remote-User $auth_user;
                proxy_http_version 1.1;
                proxy_set_header Upgrade $http_upgrade;
                proxy_set_header Connection "upgrade";
              }

              location /calibre-web/ {
                auth_request /_auth;
                auth_request_set $auth_user $upstream_http_x_remote_user;
                error_page 401 = @portal_login;
                proxy_pass http://127.0.0.1:8083/;
                proxy_set_header Host $host;
                proxy_set_header Remote-User $auth_user;
                proxy_set_header X-Script-Name /calibre-web;
                proxy_set_header X-Scheme $scheme;
                proxy_http_version 1.1;
                proxy_set_header Upgrade $http_upgrade;
                proxy_set_header Connection "upgrade";
              }

              location /navidrome/ {
                auth_request /_auth;
                auth_request_set $auth_user $upstream_http_x_remote_user;
                error_page 401 = @portal_login;
                proxy_pass http://127.0.0.1:4533/navidrome/;
                proxy_set_header Host $host;
                proxy_set_header Remote-User $auth_user;
              }

            '';
          };
        };

        networking.firewall.allowedTCPPorts = [ 80 ];
      };
    };
}
