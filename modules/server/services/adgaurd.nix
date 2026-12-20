_: {
  local.modules.adgaurd.system = {
    systemd.services.adguardhome.unitConfig.OnFailure = "notify-email@adguardhome.service";

    services.adguardhome = {
      enable = true;
      openFirewall = true;
      settings = {
        http.address = "0.0.0.0:3000";
        dns = {
          bind_hosts = [
            "192.168.1.11"
            "127.0.0.1"
          ];
          upstream_dns = [
            "tls://dns.mullvad.net"
          ];
          bootstrap_dns = [
            "194.242.2.2"
          ];
          fallback_dns = [ ];
          port = 53;
        };
      };
    };
  };
}
