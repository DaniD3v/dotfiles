{
  imports = [
    ./hardware.nix
    ./disko.nix
    ./zfs.nix

    ./network.nix
    ./incus
    ./vm.nix
  ];

  services.openssh = {
    enable = true;

    settings = {
      PasswordAuthentication = false;
      AllowUsers = [
        "notyou"
        "eschb"
      ];
    };
  };
  users.users.notyou-minimal.openssh.authorizedKeys.keyFiles = [
    ../../user/notyou-minimal/ssh_key.pub
  ];
  users.users.eschb = {
    isNormalUser = true;
    openssh.authorizedKeys.keyFiles = [ ../../user/eschb/ssh_key.pub ];
  };

  dotfiles = {
    users = {
      "notyou-minimal" = {
        isNormalUser = true;
        extraGroups = [
          "wheel"
          "input"
        ];
      };
    };
  };

  time.timeZone = "Europe/Vienna";
  i18n.defaultLocale = "en_US.UTF-8";

  # boot past failed mounts so the router and sshd still come up
  systemd.enableEmergencyMode = false;

  system.stateVersion = "23.11";
}
