_: {
  local.modules.prometheus.system = {
    systemd.services.prometheus.unitConfig.OnFailure = "notify-email@prometheus.service";

    services.prometheus = {
      enable = true;
      port = 9091;
      exporters = {
        node = {
          enable = true;
          enabledCollectors = [ "systemd" ];
          port = 9100;
        };
      };

      scrapeConfigs = [
        {
          job_name = "home-server";
          static_configs = [
            {
              targets = [ "localhost:9100" ];
            }
          ];
        }
      ];
    };
  };
}
