_: {
  local.modules.transmission.system = {
    systemd.tmpfiles.rules = [
      "d /srv/media/.incomplete 0755 transmission transmission -"
      "d /srv/media/downloads 0755 transmission transmission -"
      "d /srv/media/downloads/lidarr 0755 transmission transmission -"
      "a+ /srv/media/music - - - - group:transmission:rwx"
      "A+ /srv/media/music - - - - group:transmission:rwx"
    ];

    systemd.services.transmission.vpnConfinement = {
      enable = true;
      vpnNamespace = "mullvad";
    };

    services.transmission = {
      enable = true;
      openFirewall = true;
      settings = {
        download-dir = "/srv/media/downloads";
        incomplete-dir = "/srv/media/.incomplete";

        rpc-bind-address = "0.0.0.0";
        rpc-port = 9090;
        rpc-whitelist-enabled = false;
        rpc-host-whitelist-enabled = false;

        rpc-authentication-required = true;
        rpc-username = "transmission";
        rpc-password = "iguessthis";

        download-queue-enabled = true;
        download-queue-size = 5;
        speed-limit-down-enabled = false;
        speed-limit-up-enabled = false;
        upload-slots-per-torrent = 14;
      };
    };
  };
}
