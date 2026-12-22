_: {
  local.modules.prowlarr.system = {
    systemd.services.prowlarr = {
      unitConfig.OnFailure = "notify-email@prowlarr.service";
      vpnConfinement = {
        enable = true;
        vpnNamespace = "mullvad";
      };
    };

    services.prowlarr = {
      enable = true;
      openFirewall = true;
    };
  };
}
