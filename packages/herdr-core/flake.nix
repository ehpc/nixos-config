{
  description = "Packaged Herdr Core terminal runtime";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
      mkHerdrCore =
        pkgs:
        let
          version = "0.1.23";
          targets = {
            x86_64-linux = {
              arch = "x86_64";
              hash = "sha256-wneaGD2NrlGD4Io0krf8sk6V1domOGQoNlqISpwCBm0=";
            };
            aarch64-linux = {
              arch = "aarch64";
              hash = "sha256-fqLUo+0dW4uTMx9yZmqr9uIZ3HPBeRqEq0/0pu+TSD0=";
            };
          };
          target = targets.${pkgs.stdenv.hostPlatform.system};
        in
        pkgs.stdenvNoCC.mkDerivation {
          pname = "herdr-core";
          inherit version;
          src = pkgs.fetchurl {
            url = "https://releases.herdr.dev/core/${version}/herdr-core-linux-${target.arch}.tar.gz";
            inherit (target) hash;
          };
          sourceRoot = ".";
          nativeBuildInputs = [ pkgs.makeWrapper ];

          installPhase = ''
            runHook preInstall
            install -Dm755 herdr-core "$out/libexec/herdr-core"
            install -Dm644 LICENSE "$out/share/licenses/herdr-core/LICENSE"
            install -Dm644 THIRD-PARTY-NOTICES "$out/share/licenses/herdr-core/THIRD-PARTY-NOTICES"
            mkdir -p "$out/bin"
            makeWrapper "$out/libexec/herdr-core" "$out/bin/herdr-core" \
              --suffix PATH : ${pkgs.lib.makeBinPath [ pkgs.bash pkgs.coreutils pkgs.openssh pkgs.systemd ]}
            ln -s herdr-core "$out/bin/hc"
            runHook postInstall
          '';

          meta = {
            description = "Terminal runtime for coding agents";
            homepage = "https://github.com/herdrdev/herdr-core";
            license = pkgs.lib.licenses.asl20;
            mainProgram = "hc";
            platforms = systems;
          };
        };
    in
    {
      overlays.default = final: _prev: {
        herdr-core = mkHerdrCore final;
      };
      packages = forAllSystems (system: {
        herdr-core = mkHerdrCore nixpkgs.legacyPackages.${system};
        default = self.packages.${system}.herdr-core;
      });
    };
}
