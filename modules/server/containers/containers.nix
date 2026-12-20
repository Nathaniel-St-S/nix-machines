{ ... }:
{
  local.modules.containers.system =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {

      environment.systemPackages = with pkgs; [
        podman-compose
        podman-tui
        skopeo
        dive
        buildah
        crane
        ctop
      ];

      # Virtual Machines
      virtualisation.containers.enable = true;
      virtualisation.oci-containers.backend = "podman";

      virtualisation = {
        podman = {
          enable = true;
          dockerCompat = true;
          defaultNetwork.settings.dns_enabled = true;
        };
      };

    };
}
