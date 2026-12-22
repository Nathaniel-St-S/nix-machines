_: {
  local.modules.flaresolverr.system = {

    systemd.services.flaresolverr = {
      vpnConfinement = {
        enable = true;
        vpnNamespace = "mullvad";
      };
      unitConfig.OnFailure = "notify-email@flaresolverr.service";
    };

    services.flaresolverr = {
      enable = true;
      port = 8191;
      openFirewall = false;
    };
  };
}
