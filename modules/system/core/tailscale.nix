_: {
  local.modules.tailscale.system = {
    networking.firewall = {
      trustedInterfaces = [ "tailscale0" ];
      interfaces.tailscale0.allowedTCPPorts = [ 2227 ];
      checkReversePath = "loose";
    };
    services.tailscale = {
      enable = true;
      openFirewall = true;
    };
    my.persistence.directories = [
      "/var/lib/tailscale"
    ];
  };
}
