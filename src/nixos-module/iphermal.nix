{
  lib,
  pkgs,
  utils,
  config,
  options,
  flakeInputs,
  ...
}:
with lib;
{
  imports = [ flakeInputs.preservation.nixosModules.default ];

  # TODO: helper script that moves old data outside the preserve list into roots/pre-iphermal

  options.iphermal = {
    enable = mkEnableOption "a fresh root directory on every boot";

    path = {
      persistentMount = mkOption {
        type = types.path;
        default = "/persistent";

        example = "/data/persistent";
        description = "Where the real root filesystem is mounted.";
      };

      rootsDirectory = mkOption {
        type = types.path;
        default = "/roots";

        example = "/old-roots";
        description = "Path in `persistentMount` where all of the roots are stored.";
      };

      currentRootSymlink = mkOption {
        type = types.nullOr types.str;
        default = "current";

        description = "Name of a symlink in `rootsDirectory` to the current root, or `null` for none.";
      };
    };

    preserve = mkOption {
      type = options.preservation.preserveAt.type.nestedTypes.elemType;
      default = { };

      example = {
        directories = [ "/home" ];
      };
      description = "What to keep across reboots, as `preservation.preserveAt.<persistentMount>`.";
    };

    preserveRequired = mkOption {
      type = types.bool;
      default = true;

      example = false;
      description = "Whether to keep `/nix`, `/var/lib/nixos` and `/etc/machine-id`, which most NixOS systems need.";
    };

    keepRootsFor = mkOption {
      type = types.nullOr types.str;
      default = "30d";

      example = null;
      description = "Age after which old roots get deleted, or `null` to keep them forever.";
    };
  };

  config =
    let
      cfg = config.iphermal;

      fileSystems = {
        # the actual root partition
        "/" = {
          mountPoint = cfg.path.persistentMount;
          neededForBoot = true;

          # no peer group -> mounts in preserved directories don't show up here a second time
          options = [ "private" ];
        };

        # nixos asserts an fstab entry for /.
        __iphermal-root = {
          mountPoint = "/";

          # the directory to use is set in the /sysroot drop-in below. See the comment there
          device = "replaced-by-iphermal-drop-in";
          fsType = "none";

          options = [ "bind" ];
        };
      };
    in
    mkIf cfg.enable {
      inherit fileSystems;
      virtualisation = optionalAttrs (options.virtualisation ? fileSystems) { inherit fileSystems; };

      preservation = {
        enable = true;
        preserveAt.${cfg.path.persistentMount} = mkMerge options.iphermal.preserve.definitions;
      };

      iphermal.preserve.directories = mkIf cfg.preserveRequired [
        {
          directory = "/nix";
          inInitrd = true;
        }
        {
          directory = "/var/lib/nixos";
          inInitrd = true;
        }
      ];

      iphermal.preserve.files = mkIf cfg.preserveRequired [
        {
          file = "/etc/machine-id";
          inInitrd = true;
        }
      ];

      # systemd makes all mounts shared after switching root -> make the persistent mount private again
      systemd.services.iphermal-make-persistent-dir-private = {
        # the default dependencies wait for sysinit.target, which waits for the preserved mounts
        unitConfig.DefaultDependencies = false;

        after = [ "${utils.escapeSystemdPath cfg.path.persistentMount}.mount" ];
        wantedBy = [ "preservation.target" ];

        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          ExecStart = "${getExe' pkgs.util-linux.mount "mount"} --make-private ${cfg.path.persistentMount}";
        };
      };

      iphermal.preserve.commonMountUnitConfig.After = [ "iphermal-make-persistent-dir-private.service" ];

      boot.initrd.systemd.mounts =
        let
          # the real root filesystem, which iphermal mounts at persistentMount instead
          persistent = config.fileSystems."/";
        in
        [
          {
            where = "/run/iphermal-persistent-dir";
            what = persistent.device;
            type = persistent.fsType;
            options = concatStringsSep "," persistent.options;

            requiredBy = [ "sysroot.mount" ];
            before = [ "sysroot.mount" ];
          }

          {
            # fstab escapes `%b`, so the boot id goes into a drop-in
            where = "/sysroot";
            what = "/run/iphermal-persistent-dir${cfg.path.rootsDirectory}/%b";
            overrideStrategy = "asDropin";
          }
        ];

      systemd.tmpfiles.settings.iphermal =
        let
          roots = "${cfg.path.persistentMount}${cfg.path.rootsDirectory}";
        in
        mkMerge [
          (mkIf (cfg.keepRootsFor != null) {
            ${roots}.e.age = cfg.keepRootsFor;
            "${roots}/%b".x = { };
          })

          (mkIf (cfg.path.currentRootSymlink != null) {
            "${roots}/${cfg.path.currentRootSymlink}" = {
              "L+".argument = "%b";
              x = { };
            };
          })
        ];
    };
}
