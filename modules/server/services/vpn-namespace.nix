_: {
  local.modules.vpn-namespace.system =
    { inputs, config, ... }:
    {

      imports = [ inputs.vpn-confinement.nixosModules.default ];

      age.secrets.mullvad-wg.file = "${inputs.secrets}/server/mullvad-wg.conf.age";

      systemd.services.mullvad = {
        after = [ "agenix-install-secrets.service" ];
        requires = [ "agenix-install-secrets.service" ];
      };

      vpnNamespaces.mullvad = {
        enable = true;
        wireguardConfigFile = config.age.secrets.mullvad-wg.path;

        allowedIngress = [
          "192.168.1.0/24"
          "100.64.0.0/10"
        ];

        portMappings = [
          {
            from = 9090;
            to = 9090;
            protocol = "tcp";
          } # Transmission RPC
          {
            from = 9696;
            to = 9696;
            protocol = "tcp";
          } # Prowlarr
          {
            from = 8686;
            to = 8686;
            protocol = "tcp";
          } # Lidarr
          {
            from = 8191;
            to = 8191;
            protocol = "tcp";
          } # FlareSolverr
        ];
      };
    };
}
