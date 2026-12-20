_: {
  local.modules.lanzaboote.system =
    {
      inputs,
      lib,
      pkgs,
      config,
      ...
    }:
    {
      imports = with inputs; [ lanzaboote.nixosModules.lanzaboote ];

      options.my.boot.secureBoot = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Boot through lanzaboote (secure boot). Turn off on hosts that use grub.";
      };

      config = lib.mkIf config.my.boot.secureBoot {
        environment.systemPackages = with pkgs; [ sbctl ];
        my.persistence.directories = [ "/var/lib/sbctl" ];

        boot.loader.systemd-boot.enable = lib.mkForce false;
        boot.lanzaboote = {
          enable = true;
          pkiBundle = "/var/lib/sbctl";
        };
      };
    };
}
