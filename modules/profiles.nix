{ config, ... }:

let
  m = config.local.modules;
  p = config.local.profiles;
in
{
  local.profiles = {
    minimal = {
      imports = with m; [
        audio
        globals
        boot
        locale
        networking
        security
        lanzaboote
        settings
        ssh
        user
      ];
    };

    nixosCore = {
      imports = [
        p.minimal
      ]
      ++ (with m; [
        nh
        btrfs-backups
        disko
        assertions
        display-manager
        tailscale
      ]);
    };

    homeManagerCore = {
      imports = with m; [
        dev
        sessionVars
        git
        xdg
      ];
    };

    shell = {
      imports = with m; [
        zsh
        oh-my-posh
        carapace
        nix-index
        nix-compat
        zoxide
        nushell
        shell-aliases
        nvim
        tmux
      ];
    };

    graphical =
      { lib, ... }:
      {
        imports = with m; [
          defaults
          keys
          umbriel
          printing
          portal
          fonts
          spotify
          gtk
          zen
          noctalia
          ghostty
          kitty
          libreoffice
          nautilus
          luciole
        ];

        services.udisks2.enable = true;
        my.session.displayManager = lib.mkDefault "noctalia-greeter";
        my.boot = {
          timeout = lib.mkDefault 0;
          silent = lib.mkDefault true;
          plymouth = {
            enable = lib.mkDefault true;
            theme = lib.mkDefault "hands-of-nix";
          };
        };
      };

    workstation = {
      imports = with m; [
        mullvad
        keyd
        preservation
        zram
        power
        steam
      ];
    };

    laptop =
      { ... }:
      {
        imports = with m; [ bluetooth ];
        services.logind.settings.Login = {
          HandleLidSwitch = "suspend";
          HandleLidSwitchExternalPower = "suspend";
        };
      };

    containers = {
      imports = with m; [
        # calibreweb
        containers
        # homarr
        jellyseer
        kavita
        # navidrome
      ];
    };

    services = {
      imports = with m; [
        adgaurd
        authentik
        avahi
        cloudflared
        collabora-online
        endlessh
        fail2ban
        flaresolverr
        grafana
        # [TODO]: Re-Enable when I have the proper hardware to support home automation
        # home-assistant
        immich
        jellyfin
        lidarr
        # lldap
        nextcloud
        nginx
        nightly-builder
        # website
        prometheus
        prowlarr
        tailscale
        transmission
        vaultwarden
        vpn-namespace
        zfs
      ];
    };

    server = {
      imports =
        (with p; [
          containers
          services
        ])
        ++ (with m; [
          acls
          # notifications
        ]);
    };
  };
}
