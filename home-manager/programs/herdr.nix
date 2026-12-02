{ config, lib, pkgs, ... }:
{
  home.packages = [
    pkgs.herdr-core
    pkgs.herdr-app
  ];

  # The official phone/SSH bootstrap also looks here before a login profile loads.
  home.file.".local/bin/hc".source = "${pkgs.herdr-core}/bin/hc";
  home.file.".local/bin/herdr-core".source = "${pkgs.herdr-core}/bin/herdr-core";
  home.file.".local/bin/herdr-app".source = "${pkgs.herdr-app}/bin/herdr-app";

  systemd.user.services.herdr-core = {
    Unit.Description = "Start the official Herdr terminal runtime";
    Service = {
      Type = "oneshot";
      # Core owns its transient systemd services and terminal holders. Do not
      # stop them on Home Manager switches or compete with an existing core.
      ExecStart = "${lib.getExe pkgs.herdr-core} server start";
      RemainAfterExit = true;
      WorkingDirectory = "%h";
      Environment = [
        "PATH=${lib.makeBinPath [ pkgs.herdr-core pkgs.bash pkgs.coreutils pkgs.openssh pkgs.systemd ]}:%h/.local/bin:%h/bin:%h/.nix-profile/bin:/etc/profiles/per-user/${config.home.username}/bin:/run/wrappers/bin:/run/current-system/sw/bin"
        "SHELL=${lib.getExe pkgs.bash}"
      ];
    };
    Install.WantedBy = [ "default.target" ];
  };
}
