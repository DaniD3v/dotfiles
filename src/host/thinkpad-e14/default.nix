{ pkgs, ... }:
{
  imports = [
    ./hardware.nix

    ./sddm.nix
    ./netbird.nix
    ./tailscale.nix
  ];

  iphermal = {
    enable = true;

    preserve.directories = [
      # TODO: drop once users.mutableUsers = false
      {
        directory = "/etc";
        inInitrd = true;
      }

      # TODO: only keep the xdg dirs
      "/home"

      "/var/log"
      "/var/lib/bluetooth"
      "/var/lib/fprint"
      "/var/lib/NetworkManager"
      "/var/lib/tailscale"
      "/var/lib/netbird-homelab"
      "/var/lib/systemd/timers"
      "/var/lib/systemd/backlight"
      "/var/lib/systemd/rfkill"
    ];
  };

  # it only checks for a mount point, then fails because the bind mount isn't tmpfs
  systemd.suppressedSystemUnits = [ "systemd-machine-id-commit.service" ];

  hardware.bluetooth.enable = true;

  environment.systemPackages = with pkgs; [
    gnome-text-editor
    alacritty
    librewolf
    nautilus

    fastfetch
    nushell
    helix
    btop
    git
  ];

  networking.networkmanager.enable = true;
  # HACK: don't hold back user services until the network is online
  systemd.services.NetworkManager-wait-online.enable = false;

  networking.firewall = {
    # allow KDE Connect
    allowedTCPPortRanges = [
      {
        from = 1714;
        to = 1764;
      }
    ];
    allowedUDPPortRanges = [
      {
        from = 1714;
        to = 1764;
      }
    ];
  };

  nixpkgs.config.allowUnfreePackages = [
    "steam"
    "steam-unwrapped"
  ];

  programs = {
    steam.enable = true;
    gnome-disks.enable = true;

    nix-ld = {
      enable = true;
      libraries = with pkgs; [
        libgcc.lib
      ];
    };

    wireshark = {
      enable = true;
      package = pkgs.wireshark;
    };
  };

  # HACK: k3d rootless
  systemd.services."user@".serviceConfig.Delegate = "cpuset";

  # enable podman on user accounts
  virtualisation = {
    podman.enable = true;
  };

  services = {
    # enrolled imperatively with `fprintd-enroll`
    fprintd.enable = true;

    gvfs.enable = true;
    udisks2.enable = true;

    upower.enable = true;
  };

  dotfiles = {
    users = {
      "notyou" = {
        isNormalUser = true;
        extraGroups = [
          "wheel"
          "networkmanager"
          "input"
          "dialout"
          "wireshark"
        ];
      };
    };

    boot = {
      secureBoot.enable = true;

      animation.enable = true;
      skipGenerationChooser = true;
    };

    desktop = {
      enable = true;
      default = "hyprland";
    };
  };

  time.timeZone = "Europe/Vienna";
  i18n.defaultLocale = "en_US.UTF-8";

  system.stateVersion = "26.11";
}
