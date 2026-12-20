_: {
  local.modules.nginx.system =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [ nginx ];
      services.nginx = {
        enable = true;
        recommendedGzipSettings = true;
        appendConfig = ''
          error_log stderr info;
        '';
      };

      networking.firewall.allowedTCPPorts = [ 80 ];
    };
}
