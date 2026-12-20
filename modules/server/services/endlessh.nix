_: {
  local.modules.endlessh.system = {
    services.endlessh = {
      enable = true;
      port = 22;
      openFirewall = true;
    };
  };
}
