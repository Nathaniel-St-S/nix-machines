{ ... }:
{
  local.modules.avahi.system =
    {
      inputs,
      lib,
      config,
      pkgs,
      ...
    }:
    {
      services.avahi = {
        enable = true;
        nssmdns4 = true;
      };
    };
}
