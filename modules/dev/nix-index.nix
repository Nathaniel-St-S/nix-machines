_: {
  local.modules.nix-index.home = {
    programs = {
      nix-index-database.comma.enable = true;
      command-not-found.enable = false;
      nix-index = {
        enable = true;
        enableZshIntegration = true;
        enableNushellIntegration = true;
      };
    };
  };
}
