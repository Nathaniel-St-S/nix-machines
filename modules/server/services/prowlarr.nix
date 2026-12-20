_: {
  local.modules.prowlarr.system = {
    systemd.services.prowlarr.unitConfig.OnFailure = "notify-email@prowlarr.service";

    services.prowlarr = {
      enable = true;
      openFirewall = true;
    };
  };
}
