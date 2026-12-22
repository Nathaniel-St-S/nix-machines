_: {
  local.modules.cloudflared.system =
    {
      inputs,
      config,
      pkgs,
      ...
    }:
    {
      age.secrets.cloudflare-tunnel-token = {
        file = "${inputs.secrets}/server/cloudflare/tunnel_token.age";
        mode = "0400";
      };

      environment.systemPackages = with pkgs; [ cloudflared ];

      services.cloudflared = {
        enable = true;
        tunnels = {
          ${config.my.cloudflaredTarget} = {
            credentialsFile = config.age.secrets.cloudflare-tunnel-token.path;
            default = "http_status:404";
          };
        };
      };

      systemd.services."cloudflared-tunnel-${config.my.cloudflaredTarget}" = {
        after = [
          "network-online.target"
          "nginx.service"
        ];
        wants = [
          "network-online.target"
        ];
        bindsTo = [ "nginx.service" ];
        partOf = [ "nftables.service" ];
        serviceConfig = {
          Restart = "on-failure";
          RestartSec = "5s";
        };
        unitConfig.OnFailure = "notify-email@cloudflared.service";
      };
    };
}
