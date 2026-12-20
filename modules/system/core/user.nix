_: {
  local.modules.user.system =
    {
      inputs,
      dlib,
      lib,
      pkgs,
      config,
      ...
    }:
    let
      username = config.my.username;
    in
    {
      options.my.user.extraGroups = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
      };

      config = {
        systemd.sysusers.enable = false;
        services.userborn.enable = true;

        age.secrets."${username}-password".file = "${inputs.secrets}/users/${username}/password.age";

        users = {
          mutableUsers = false;
          users = {
            root.hashedPassword = "!";
            ${username} = {
              isNormalUser = true;
              uid = 1000;
              hashedPasswordFile = config.age.secrets."${username}-password".path;
              shell = pkgs.zsh;
              openssh.authorizedKeys.keys = dlib.ssh.allKeys;
              extraGroups = [
                "wheel"
                "networkmanager"
                "audio"
                "video"
                "input"
                "keyd"
              ]
              ++ config.my.user.extraGroups;
            };
          };
        };
      };
    };
}
