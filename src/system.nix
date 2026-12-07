{
  flakeInputs,
  specialArgs,
  ...
}:
rec {
  buildHost =
    hostname: hostConfig:
    flakeInputs.nixpkgs.lib.nixosSystem {
      modules =
        (import ./nixos-module)
        ++ (import ./shared-module)
        ++ [
          hostConfig
          flakeInputs.disko.nixosModules.default

          {
            networking.hostName = hostname;
          }
        ];

      inherit specialArgs;
    };

  hosts = builtins.mapAttrs buildHost (import ./host);
}
