{ inputs, ... }:
{
  local.modules.disko.system =
    { lib, config, ... }:
    let
      bootLabel = "${config.networking.hostName}-boot";
      rootLabel = "${config.networking.hostName}-root";
      cfg = config.my.disk;
      mirrored = cfg.mirror != null;
      zfsPartition = label: {
        inherit label;
        size = "100%";
        content = {
          type = "zfs";
          pool = cfg.zfs.pool;
        };
      };
      rootFs =
        if config.my.disk.encrypt then "/dev/mapper/cryptroot" else "/dev/disk/by-partlabel/${rootLabel}";
      btrfs = {
        type = "btrfs";
        extraArgs = [ "-f" ];
        subvolumes = {
          "/@" = {
            mountpoint = "/";
          };
          "/@nix" = {
            mountpoint = "/nix";
            mountOptions = [ "noatime" ];
          };
          "/@persist" = {
            mountpoint = "/persist";
          };
          "/@snapshots" = {
            mountpoint = "/.snapshots";
          };
        };
        postCreateHook = ''
          MNT=$(mktemp -d)
          mount ${rootFs} "$MNT" -o subvol=/
          btrfs subvolume snapshot -r "$MNT/@" "$MNT/@blank"
          umount "$MNT"
        '';
      };
    in
    {
      imports = [ inputs.disko.nixosModules.disko ];

      options.my.disk = {
        device = lib.mkOption {
          type = lib.types.str;
          description = "Disk disko formats at install time. Use a /dev/disk/by-id path.";
        };
        mirror = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = null;
          description = "Second disk mirrored with the first (zfs layout only). Use a /dev/disk/by-id path.";
        };
        encrypt = lib.mkEnableOption "LUKS on the root partition";
        layout = lib.mkOption {
          type = lib.types.enum [
            "btrfs"
            "zfs"
          ];
          default = "btrfs";
          description = "Filesystem layout disko creates.";
        };
        zfs = {
          pool = lib.mkOption {
            type = lib.types.str;
            default = "tank";
          };
          extraDatasets = lib.mkOption {
            type = lib.types.attrs;
            default = { };
            description = "Datasets added to the default root, root/nixos, home and persist ones.";
          };
        };
      };

      config.disko.devices = lib.mkMerge [
        (lib.mkIf (cfg.layout == "btrfs") {
          disk.main =
            {
              type = "disk";
              device = config.my.disk.device;
              content = {
                type = "gpt";
                partitions = {
                  ESP = {
                    label = bootLabel;
                    size = "1G";
                    type = "EF00";
                    content = {
                      type = "filesystem";
                      format = "vfat";
                      mountpoint = "/boot";
                      mountOptions = [
                        "fmask=0077"
                        "dmask=0077"
                      ];
                    };
                  };
                  root = {
                    label = rootLabel;
                    size = "100%";
                    content =
                      if config.my.disk.encrypt then
                        {
                          type = "luks";
                          name = "cryptroot";
                          settings.crypttabExtraOpts = [ "tpm2-device=auto" ];
                          content = btrfs;
                        }
                      else
                        btrfs;
                  };
                };
              };
            };
        })

        (lib.mkIf (cfg.layout == "zfs") {
          disk.main = {
            type = "disk";
            device = cfg.device;
            content = {
              type = "gpt";
              partitions = {
                ESP = {
                  label = bootLabel;
                  size = "1G";
                  type = "EF00";
                  content = {
                    type = "filesystem";
                    format = "vfat";
                    mountpoint = "/boot";
                    mountOptions = [
                      "fmask=0077"
                      "dmask=0077"
                    ];
                  };
                };
                root = zfsPartition rootLabel;
              };
            };
          };

          disk.mirror = lib.mkIf mirrored {
            type = "disk";
            device = cfg.mirror;
            content = {
              type = "gpt";
              partitions = {
                ESP = {
                  label = "${bootLabel}-mirror";
                  size = "1G";
                  type = "EF00";
                  content = {
                    type = "filesystem";
                    format = "vfat";
                    mountpoint = "/boot-fallback";
                    mountOptions = [
                      "fmask=0077"
                      "dmask=0077"
                      "nofail"
                      "x-systemd.device-timeout=5"
                    ];
                  };
                };
                root = zfsPartition "${rootLabel}-mirror";
              };
            };
          };

          zpool.${cfg.zfs.pool} = {
            type = "zpool";
            mode = if mirrored then "mirror" else "";
            options.ashift = "12";
            rootFsOptions = {
              compression = "zstd";
              atime = "off";
              xattr = "sa";
              acltype = "posix";
              "com.sun:auto-snapshot" = "true";
            };
            datasets = {
              "root" = {
                type = "zfs_fs";
                options.mountpoint = "none";
              };
              "root/nixos" = {
                type = "zfs_fs";
                mountpoint = "/";
                options.mountpoint = "legacy";
              };
              "home" = {
                type = "zfs_fs";
                mountpoint = "/home";
                options.mountpoint = "legacy";
              };
              "persist" = {
                type = "zfs_fs";
                mountpoint = "/persist";
                options.mountpoint = "legacy";
              };
            }
            // cfg.zfs.extraDatasets;
          };
        })
      ];
    };
}
