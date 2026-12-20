_: {
  local.modules.lldap.system =
    {
      inputs,
      config,
      pkgs,
      ...
    }:
    {
      age.secrets.lldap-admin-password = {
        file = "${inputs.secrets}/server/lldap/admin_password.age";
        mode = "0400";
      };

      systemd.services.lldap = {
        preStart = ''
          if [ ! -f /var/lib/lldap/cert.pem ]; then
            ${pkgs.openssl}/bin/openssl req -x509 -newkey rsa:2048 -nodes \
              -keyout /var/lib/lldap/key.pem \
              -out /var/lib/lldap/cert.pem \
              -days 3650 \
              -subj "/CN=localhost"
            chown lldap:lldap /var/lib/lldap/key.pem /var/lib/lldap/cert.pem
            chmod 600 /var/lib/lldap/key.pem
          fi
        '';

        serviceConfig.LoadCredential = [
          "lldap-admin-password:${config.age.secrets.lldap-admin-password.path}"
        ];

        unitConfig.OnFailure = "notify-email@lldap.service";
      };

      services.lldap = {
        enable = true;
        settings = {
          ldap_base_dn = "dc=home,dc=server";
          ldap_port = 3890;
          http_port = 17170;
          ldap_host = "127.0.0.1";
          http_url = "http://127.0.0.1:17170";
          key_file = "/var/lib/lldap/private_key";
          database_url = "sqlite:///var/lib/lldap/users.db?mode=rwc";
          ldap_user_pass_file = "/run/credentials/lldap.service/lldap-admin-password";
          force_ldap_user_pass_reset = "always";

          ldaps_options = {
            enabled = true;
            port = 6360;
            cert_file = "/var/lib/lldap/cert.pem";
            key_file = "/var/lib/lldap/key.pem";
          };
        };
      };
    };
}
