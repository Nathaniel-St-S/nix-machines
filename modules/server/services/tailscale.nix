_: {
  local.modules.tailscale.system = {
    networking.firewall = {
      trustedInterfaces = [ "tailscale0" ];
      interfaces.tailscale0.allowedTCPPorts = [ 2227 ];
    };

    services.tailscale.enable = true;
  };
}
