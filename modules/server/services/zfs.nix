_: {
  local.modules.zfs.system =
    { pkgs, ... }:
    {
      boot.zfs.forceImportRoot = true;

      environment.systemPackages = with pkgs; [ zfs-prune-snapshots ];

      services.zfs = {
        trim.enable = true;
        autoSnapshot = {
          enable = true;
          frequent = 4;
          hourly = 24;
          daily = 7;
          weekly = 4;
          monthly = 3;
        };
        autoScrub = {
          enable = true;
          interval = "monthly";
        };
      };
    };
}
