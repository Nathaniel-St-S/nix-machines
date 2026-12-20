_: {
  local.modules.fail2ban.system = {
    services.fail2ban = {
      enable = true;
      maxretry = 3;
      ignoreIP = [
        "127.0.0.1/8"
        "192.168.0.0/24"
        "192.168.1.0/24"
        "100.64.0.0/10"
      ];
      jails.sshd.settings = {
        enabled = true;
        port = 2227;
        action = "%(action_mw)s";
      };
    };
  };
}
