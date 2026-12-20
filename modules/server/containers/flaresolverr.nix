_: {
  local.modules.flaresolverr.system = {
    systemd.services."podman-flaresolverr".unitConfig.OnFailure =
      "notify-email@podman-flaresolverr.service";

    virtualisation.oci-containers.containers.flaresolverr = {
      image = "ghcr.io/flaresolverr/flaresolverr:latest";
      autoStart = true;

      ports = [
        "8191:8191"
      ];

      environment = {
        LOG_LEVEL = "info";
        LOG_HTML = "false";
        CAPTCHA_SOLVER = "none";
        TZ = "America/New_York";
      };

      extraOptions = [
        "--dns=192.168.1.11"
      ];
    };
  };
}
