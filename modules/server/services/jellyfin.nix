_: {
  local.modules.jellyfin.system = { config, ... }: {
    systemd.tmpfiles.rules = [
      "a+ /srv/media - - - - group:jellyfin:rx"
      "a+ /srv/media/shows - - - - group:jellyfin:rx"
      "a+ /srv/media/movies - - - - group:jellyfin:rx"
      "a+ /srv/media/anime - - - - group:jellyfin:rx"
      "A+ /srv/media - - - - group:jellyfin:rx"
      "A+ /srv/media/movies - - - - group:jellyfin:rx"
      "A+ /srv/media/shows - - - - group:jellyfin:rx"
      "A+ /srv/media/anime - - - - group:jellyfin:rx"
    ];

    systemd.services.jellyfin.unitConfig.OnFailure = "notify-email@jellyfin.service";

    networking.firewall.allowedTCPPorts = [ 8096 ];

    services = {
      jellyfin = {
        enable = true;
        openFirewall = true;
        user = "jellyfin";
        group = "jellyfin";
      };

      cloudflared.tunnels.${config.my.cloudflaredTarget}.ingress = {
        "jellyfin.nscshomeserver.xyz" = "http://localhost:80";
      };

      nginx.virtualHosts."jellyfin.nscshomeserver.xyz" = {
        extraConfig = ''
          access_log /var/log/nginx/jellyfin-access.log;
        '';
        locations."/" = {
          proxyPass = "http://127.0.0.1:8096";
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
