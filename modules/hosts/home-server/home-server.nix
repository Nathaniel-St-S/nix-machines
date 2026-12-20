_: {
  local.hosts.home-server = {
    stateVersion = "25.11";
    kernel = "latest_zfs";
    filesystem = "zfs";
    disk = "/dev/disk/by-id/ata-WDC_WD80EMAZ-00WJTA0_7SGTXX2C";
    mirrorDisk = "/dev/disk/by-id/ata-WDC_WD80EMAZ-00WJTA0_7PGMJ2AG";
    facterReport = ./facter.json;

    profiles = [
      "shell"
      "server"
    ];

    extraModules = [
      (
        { pkgs, ... }:
        {
          my = {
            boot = {
              bootloader = "grub";
              timeout = 5;
              secureBoot = false;
            };
            networking.networkmanager = false;
            persistence.warnIfDisabled = false;
            etcOverlay = false;
            flakePath = "/srv/server-config";
            allowUnfree = true;
            user.extraGroups = [
              "admins"
              "lidarr"
            ];
            disk.zfs.extraDatasets = {
              "srv" = {
                type = "zfs_fs";
                options.mountpoint = "/srv";
              };
              "srv/media" = {
                type = "zfs_fs";
                options.mountpoint = "/srv/media";
              };
            };
            mullvad = {
              gui = false;
              allowLan = true;
              customDns = "127.0.0.1";
              bypassSubnets = [ "192.168.1.0/24" ];
            };

            extraPackages = with pkgs; [
              # System essentials
              psmisc
              file
              htop
              lshw
              pciutils
              sqlite

              # Boot & hardware
              efibootmgr
              kitty.terminfo
              ghostty.terminfo

              # Storage management
              parted
              gptfdisk
              dosfstools
              smartmontools
              testdisk
              ddrescue
              mbuffer

              # System-level compression
              zstd
              lz4

              # Network infrastructure & diagnostics
              ethtool
              conntrack-tools
              dnsutils
              traceroute
              mtr
              tcpdump
              nmap
              iperf3
              lsof
              speedtest-cli
              iftop
              nethogs
              samba
              nftables
              nftrace

              # System monitoring & performance
              sysstat
              iotop
              lnav

              # Media
              ffmpeg-full
              flac
              sox
              imagemagick
              mkvtoolnix
              eyed3

              # Backups
              rclone
              age
              pv

              # Mail service
              msmtp
              mailutils
            ];
          };

          environment.variables.TERMINFO_DIRS = [ "/run/current-system/sw/share/terminfo" ];

          boot.kernel.sysctl = {
            "net.ipv4.tcp_congestion_control" = "bbr";
            "net.core.default_qdisc" = "fq";
          };

          networking = {
            hostId = "0badf00d";
            dhcpcd.enable = false;
            interfaces.eno1 = {
              useDHCP = false;
              ipv4.addresses = [
                {
                  address = "192.168.1.11";
                  prefixLength = 24;
                }
              ];
            };
            defaultGateway = "192.168.1.1";
            nameservers = [
              "1.1.1.1"
              "8.8.8.8"
            ];
            extraHosts = ''
              194.242.2.2 dns.mullvad.net
            '';
          };

          age = {
            identityPaths = [ "/root/.config/age/key.txt" ];
            # secrets = {
            #   portal-secret-key = {
            #     file = "${inputs.secrets}/server/portal/secret_key.age";
            #     owner = "portal";
            #     mode = "0400";
            #   };
            #   jellyfin-api-key = {
            #     file = "${inputs.secrets}/server/jellyfin/website_api_key.age";
            #     owner = "portal";
            #     mode = "0400";
            #   };
            #   navidrome-admin-password = {
            #     file = "${inputs.secrets}/server/navidrome/admin_password.age";
            #     owner = "portal";
            #     mode = "0400";
            #   };
            #   portal-allowed-emails = {
            #     file = "${inputs.secrets}/server/portal/allowed_emails.age";
            #     owner = "portal";
            #     mode = "0400";
            #   };
            #   lldap-admin-password = {
            #     file = "${inputs.secrets}/server/lldap/admin_password.age";
            #     mode = "0400";
            #   };
            #   lldap-admin-password-portal = {
            #     file = "${inputs.secrets}/server/lldap/admin_password.age";
            #     owner = "portal";
            #     mode = "0400";
            #   };
            # };
          };

          home-manager.backupFileExtension = "backup";
        }
      )
      # ({ config, ... }: {
      #   services.portal = {
      #     enable = true;
      #     domain = "nscshomeserver.xyz";
      #     staticDir = "/srv/portal/frontend/dist";
      #
      #     secretKeyFile = config.age.secrets.portal-secret-key.path;
      #     jellyfinApiKeyFile = config.age.secrets.jellyfin-api-key.path;
      #     navidromeAdminPasswordFile = config.age.secrets.navidrome-admin-password.path;
      #     allowedEmailsFile = config.age.secrets.portal-allowed-emails.path;
      #     lldapAdminPasswordFile = config.age.secrets.lldap-admin-password-portal.path;
      #   };
      # })
    ];

    homeModules = [
      (
        { pkgs, ... }:
        {
          my.extraPackages = with pkgs; [
            # Core Util replacement
            fzf
            zoxide
            tree
            ripgrep
            fd

            # Networking
            wget
            curl
            httpie
            rsync
            jq
            jless

            # Compression tools
            zip
            unzip
            p7zip
            xz
            pigz

            # Media tools
            mediainfo
            exiftool

            # Debugging
            ncdu
            strace
            ltrace

            # Misc
            kitty # for icat
            btop
            bat
          ];
        }
      )
    ];
  };
}
