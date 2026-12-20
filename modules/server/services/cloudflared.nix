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
          "mullvad-daemon.service"
          "nftables.service"
        ];
        wants = [
          "network-online.target"
          "mullvad-daemon.service"
        ];
        bindsTo = [ "nginx.service" ];
        partOf = [ "nftables.service" ];
        serviceConfig = {
          Restart = "on-failure";
          RestartSec = "5s";
          ExecStartPost = "+${pkgs.writeShellScript "cloudflared-nft-cgroup" ''
            ${pkgs.nftables}/bin/nft add rule inet mullvad-tailscale bypass-out \
              socket cgroupv2 level 2 "system.slice/cloudflared-tunnel-${config.my.cloudflaredTarget}.service" \
              ct mark set 0x00000f41 meta mark set 0x6d6f6c65
          ''}";
        };
        unitConfig.OnFailure = "notify-email@cloudflared.service";
      };
    };
}
