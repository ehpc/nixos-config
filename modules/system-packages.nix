{ pkgs, isDarwin, ... }:
{
  environment.systemPackages =
    with pkgs;
    [
      vim

      wget
      curl
      openssl

      unzip
      ripgrep

      net-tools
      dig

      file
    ]
    ++ (
      if isDarwin then
        [ ]
      else
        [
          gparted
          lshw
          pciutils
          traceroute
        ]
    );
}
