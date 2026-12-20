_: {
  local.modules.containers.system =
    {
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
      virtualisation = {
        containers.enable = true;
        oci-containers.backend = "podman";
        podman = {
          enable = true;
          dockerCompat = true;
          defaultNetwork.settings.dns_enabled = true;
        };
      };

    };
}
