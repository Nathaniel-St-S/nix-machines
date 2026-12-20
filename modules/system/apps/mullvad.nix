_: {
  local.modules.mullvad.system =
    {
      lib,
      pkgs,
      config,
      ...
    }:
    let
      cfg = config.my.mullvad;
      mullvad = "${config.services.mullvad-vpn.package}/bin/mullvad";
      bypassOut = lib.concatMapStringsSep "\n" (
        s: "ip daddr ${s} ct mark set 0x00000f41 meta mark set 0x6d6f6c65"
      ) cfg.bypassSubnets;
      bypassIn = lib.concatMapStringsSep "\n" (
        s: "ip saddr ${s} ct mark set 0x00000f41 meta mark set 0x6d6f6c65"
      ) cfg.bypassSubnets;
      tailscaleNftUpdate = pkgs.writeShellScript "tailscale-nft-cgroup" ''
        ${pkgs.nftables}/bin/nft -f - <<'EOF'
        flush chain inet mullvad-tailscale tailscaled-cgroup
        add rule inet mullvad-tailscale tailscaled-cgroup socket cgroupv2 level 2 "system.slice/tailscaled.service" ct mark set 0x00000f41 meta mark set 0x6d6f6c65
        EOF
      '';
    in
    {
      options.my.mullvad = {
        gui = lib.mkOption {
          type = lib.types.bool;
          default = true;
        };
        allowLan = lib.mkOption {
          type = lib.types.bool;
          default = false;
        };
        customDns = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Resolver mullvad uses instead of its own. Also frees port 53 from the resolved stub.";
        };
        bypassSubnets = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ "192.168.122.0/24" ];
          description = "Subnets that skip the VPN, alongside tailscale.";
        };
      };

      config = {
        services.mullvad-vpn = {
          enable = true;
          gui.enable = cfg.gui;
        };
        services.resolved = {
          enable = cfg.customDns == null;
          settings.Resolve.DNSStubListener = lib.mkIf (cfg.customDns != null) false;
        };
        environment.etc."mullvad-vpn" = lib.mkIf config.my.persistence.enable {
          source = "/persist/etc/mullvad-vpn";
        };

        networking = {
          firewall = {
            allowedUDPPorts = [ 41641 ];
            checkReversePath = "loose";
          };
          nftables = {
            enable = true;
            checkRuleset = false;
            tables.mullvad-tailscale = {
              family = "inet";
              content = ''
                chain tailscaled-cgroup {
                }
                chain bypass-out {
                  type route hook output priority -1; policy accept;
                  jump tailscaled-cgroup
                  ip daddr 100.64.0.0/10   ct mark set 0x00000f41 meta mark set 0x6d6f6c65
                  ip daddr 100.100.100.100 ct mark set 0x00000f41 meta mark set 0x6d6f6c65
                  ip6 daddr fd7a:115c::/32 ct mark set 0x00000f41 meta mark set 0x6d6f6c65
                  ${bypassOut}
                }
                chain bypass-in {
                  type filter hook input priority -1; policy accept;
                  ip saddr 100.64.0.0/10   ct mark set 0x00000f41 meta mark set 0x6d6f6c65
                  ip6 saddr fd7a:115c::/32 ct mark set 0x00000f41 meta mark set 0x6d6f6c65
                  ${bypassIn}
                }
              '';
            };
          };
        };

        systemd.services = {
          tailscaled = {
            serviceConfig = {
              ExecStartPost = tailscaleNftUpdate;
              ExecStopPost = "-${pkgs.nftables}/bin/nft flush chain inet mullvad-tailscale tailscaled-cgroup";
            };
            after = [
              "nftables.service"
              "mullvad-daemon.service"
            ];
            wants = [ "mullvad-daemon.service" ];
            partOf = [ "nftables.service" ];
          };

          mullvad-daemon.postStart = ''
            i=0
            while [ "$i" -lt 30 ]; do
              if ${mullvad} status >/dev/null 2>&1; then
                ${mullvad} auto-connect set on
                ${lib.optionalString cfg.allowLan "${mullvad} lan set allow"}
                ${lib.optionalString (cfg.customDns != null) "${mullvad} dns set custom ${cfg.customDns}"}
                exit 0
              fi
              sleep 1
              i=$((i + 1))
            done
            echo "mullvad-daemon not ready after 30s; skipping auto-connect" >&2
          '';
        };

        systemd.tmpfiles.rules = lib.optional config.my.persistence.enable "d /persist/etc/mullvad-vpn 0755 root root -";
        networking.nameservers = lib.mkIf (cfg.customDns != null) [ cfg.customDns ];
        networking.resolvconf.useLocalResolver = lib.mkIf (cfg.customDns == "127.0.0.1") true;
        my.persistence.directories = [
          "/var/lib/mullvad-vpn"
          "/var/cache/mullvad-vpn"
        ];
      };
    };
}
