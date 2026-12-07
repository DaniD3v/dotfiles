{
  flakeInputs,
  config,
  lib,

  # attrs to pass to `home.nix`
  configAttrs,
  ...
}:
with lib;
let
  cfgUsers = config.dotfiles.users;
in
{
  options.dotfiles.users = mkOption {
    type = types.attrsOf (
      types.submodule (
        { name, ... }:
        {
          options =
            let
              hmUsers = (import ../home.nix (configAttrs // { inherit (config.system) stateVersion; })).users;
            in
            {
              name = mkOption {
                type = types.str;
                default = hmUsers.${name}.config.home.username;

                example = "notyou";
              };

              home = mkOption {
                type = types.str;
                default = hmUsers.${name}.config.home.homeDirectory;

                example = "/home/notyou";
              };

              isNormalUser = mkEnableOption "a normal user (uid >= 1000)";
              isSystemUser = mkEnableOption "a system user (uid < 1000)";

              extraGroups = mkOption {
                type = types.listOf types.str;
                default = [ ];

                example = [
                  "wheel"
                  "dialout"
                ];
              };
            };
        }
      )
    );
    default = { };

    example = {
      "notyou".extraGroups = [
        "wheel"
      ];
    };
  };

  imports = [
    flakeInputs.home-manager.nixosModules.home-manager
  ];

  config = {
    home-manager = {
      extraSpecialArgs = configAttrs.specialArgs;

      users =
        let
          # wraps the args `home-manager.lib.homeManagerConfiguration` expects into
          # a normal home-manager module.
          homeBuildWrapper =
            {
              modules,
              ...
            }:
            {
              imports = modules;
            };

          hmUsers =
            (import ../home.nix (
              configAttrs
              // {
                builder = homeBuildWrapper;
                inherit (config.system) stateVersion;
              }
            )).users;
        in
        lib.mapAttrs (k: _: hmUsers.${k}) cfgUsers;
    };
    users.users = cfgUsers;
  };
}
