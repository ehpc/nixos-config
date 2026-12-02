{
  self,
  config,
  pkgs,
  hostname,
  isDarwin,
  system,
  nixpkgs,
  playwright-cli,
  herdr-core,
  herdr-app,
  audio-separator,
  ...
}:
{
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    substituters = [
      "https://hyprland.cachix.org"
      "https://cache.nixos-cuda.org"
    ];
    trusted-substituters = [
      "https://hyprland.cachix.org"
      "https://cache.nixos-cuda.org"
    ];
    trusted-public-keys = [
      "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
      "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
    ];
    trusted-users = [ "ehpc" ];
  };

  nixpkgs.config.allowUnfree = true;
  nixpkgs.config.permittedInsecurePackages = [ ];
  nixpkgs.overlays = [
    playwright-cli.overlays.default
    herdr-core.overlays.default
    herdr-app.overlays.default
    audio-separator.overlays.default
  ];

  imports = [
    ./codex.nix
  ]
  ++ (
    if isDarwin then
      [
        ./conf-darwin.nix
      ]
    else
      [
        ./conf-linux.nix
      ]
  );
}
