_: {
  local.modules.lidarr.system = {
    systemd.tmpfiles.rules = [
      "a+ /srv/media/music - - - - group:lidarr:rwx"
      "a+ /srv/media/downloads - - - - group:lidarr:rwx"
      "a+ /srv/media/downloads/lidarr - - - - group:lidarr:rwx"
      "A+ /srv/media/music - - - - group:lidarr:rwx"
      "A+ /srv/media/downloads - - - - group:lidarr:rwx"
      "A+ /srv/media/downloads/lidarr - - - - group:lidarr:rwx"
    ];

    systemd.services.lidarr = {
      vpnConfinement = {
        enable = true;
        vpnNamespace = "mullvad";
      };
      serviceConfig.UMask = "0002";
    };

    services.lidarr = {
      enable = true;
      openFirewall = true;
      user = "lidarr";
      group = "lidarr";
    };
  };
}
