{
  config,
  lib,
  flakeInputs,
  ...
}:
with lib;
let
  cfg = config.dotfiles.boot.secureBoot;
in
{
  imports = [ flakeInputs.lanzaboote.nixosModules.lanzaboote ];

  options.dotfiles.boot.secureBoot.enable = mkEnableOption "Secure Boot with lanzaboote-signed systemd-boot";

  config = mkIf cfg.enable {
    # lanzaboote installs its own signed systemd-boot
    boot.loader.systemd-boot.enable = false;

    boot.lanzaboote = {
      enable = true;
      pkiBundle = "/var/lib/sbctl";
    };
  };
}
