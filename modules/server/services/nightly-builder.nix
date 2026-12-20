{ inputs, ... }:
{
  local.modules.nightly-builder.system =
    { pkgs, config, ... }:
    {
      age.secrets = {
        harmonia-signing-key = {
          file = "${inputs.secrets}/server/harmonia/signing_key.age";
          mode = "0400";
        };

        forgejo-runner-token = {
          file = "${inputs.secrets}/server/forgejo-runner/token.age";
          mode = "0400";
        };

        forgejo-runner-fetch-key = {
          file = "${inputs.secrets}/server/forgejo-runner/secrets_fetch_key.age";
          mode = "0400";
        };
      };

      services = {
        forgejo-runner.instances.default = {
          enable = true;
          runtimes.host = true;
          hostPackages = with pkgs; [
            config.nix.package
            bash
            coreutils
            findutils
            gawk
            git
            nodejs
            openssh
          ];
          settings = {
            runner = {
              capacity = 2;
              labels = [ "native:host" ];
              timeout = "12h";
              envs.GIT_SSH_COMMAND = "ssh -i /run/credentials/forgejo-runner-default.service/secrets-fetch-key -o IdentitiesOnly=yes";
            };
            server.connections.default = {
              url = "https://codeberg.org";
              uuid = "2b379bab-6355-4281-8816-bf31a59d03a1";
            };
          };
          secrets.server.connections.default.token_url = config.age.secrets.forgejo-runner-token.path;
        };

        harmonia.cache = {
          enable = true;
          signKeyPaths = [ config.age.secrets.harmonia-signing-key.path ];
          settings.bind = "[::]:5050";
        };

        tailscale.enable = true;
      };

      systemd.services.forgejo-runner-default.serviceConfig.LoadCredential = [
        "secrets-fetch-key:${config.age.secrets.forgejo-runner-fetch-key.path}"
      ];

      networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ 5050 ];
      programs.ssh.knownHosts."codeberg.org".publicKey =
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIVIC02vnjFyL+I4RHfvIGNtOgJMe769VTF1VR4EB3ZB";

      nix.gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 14d";
      };
      nix.settings.min-free = 20 * 1024 * 1024 * 1024;
    };
}
