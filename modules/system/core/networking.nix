_: {
  local.modules.networking.system =
    { lib, config, ... }:
    let
      cfg = config.my.networking;
    in
    {
      options.my.networking.networkmanager = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Manage networking with NetworkManager and iwd. Turn off on hosts with a static scripted setup.";
      };

      config = {
        networking = {
          networkmanager = {
            enable = cfg.networkmanager;
            wifi = {
              backend = "iwd";
              powersave = true;
            };
            settings.keyfile.path = lib.mkIf config.my.persistence.enable "/persist/etc/NetworkManager/system-connections";
          };
          wireless.iwd = {
            enable = cfg.networkmanager;
            settings = {
              General = {
                AddressRandomization = "network";
                AddressRandomizationRange = "full";
              };
            };
          };
          stevenblack.enable = true;
          firewall = {
            enable = true;
            checkReversePath = "loose";
            trustedInterfaces = [ "tailscale0" ];
          };
        };
        services.resolved.settings.Resolve.DNSOverTLS = "opportunistic";
        services.tailscale = {
          enable = true;
          openFirewall = true;
        };
        systemd.services.NetworkManager-wait-online.enable = false;
        my.persistence.directories = [
          "/var/lib/tailscale"
        ]
        ++ lib.optionals cfg.networkmanager [
          "/var/lib/NetworkManager"
          "/var/lib/iwd"
        ];
      };
    };
}
