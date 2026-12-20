_: {
  local.modules.avahi.system =
    {
      ...
    }:
    {
      services.avahi = {
        enable = true;
        nssmdns4 = true;
      };
    };
}
