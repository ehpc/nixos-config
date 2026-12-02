{
  description = "Packaged Herdr desktop app";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
      mkHerdrApp =
        pkgs:
        let
          version = "0.1.18";
          releases = {
            x86_64-linux = {
              arch = "x86_64";
              sha256 = "8a11edd79dd40b349f7286cf51910b62e21136daf8f03005a9fd2c4dc5830f83";
            };
            aarch64-linux = {
              arch = "aarch64";
              sha256 = "3bf51505cb1e7d61e63ccdc2655e8819f4b452babead9922fe4bb6fe69e91350";
            };
          };
          release = releases.${pkgs.stdenv.hostPlatform.system};
        in
        pkgs.stdenv.mkDerivation {
          pname = "herdr-app";
          inherit version;
          src = pkgs.fetchurl {
            url = "https://releases.herdr.dev/app/${version}/herdr-app-linux-${release.arch}.tar.gz";
            inherit (release) sha256;
          };

          nativeBuildInputs = [ pkgs.autoPatchelfHook ];
          buildInputs = [
            pkgs.stdenv.cc.cc.lib
            pkgs.libxcb
            pkgs.libxkbcommon
          ];
          # The GPUI backend loads these libraries at runtime rather than linking them.
          runtimeDependencies = [
            pkgs.libGL
            pkgs.libxkbcommon
            pkgs.vulkan-loader
            pkgs.wayland
          ];

          installPhase = ''
            runHook preInstall
            install -Dm755 herdr-app "$out/bin/herdr-app"
            install -Dm644 herdr-app.svg "$out/share/icons/hicolor/scalable/apps/herdr-app.svg"
            install -Dm644 LICENSE "$out/share/licenses/herdr-app/LICENSE"
            install -Dm644 THIRD-PARTY-NOTICES "$out/share/licenses/herdr-app/THIRD-PARTY-NOTICES"
            mkdir -p "$out/share/applications"
            cat > "$out/share/applications/herdr-app.desktop" <<EOF
            [Desktop Entry]
            Type=Application
            Name=Herdr
            Comment=Terminals and coding agents that keep running
            Exec=$out/bin/herdr-app
            Icon=herdr-app
            Terminal=false
            Categories=Development;
            StartupWMClass=herdr-app
            EOF
            runHook postInstall
          '';

          # Upstream only enables app self-updates when its SVG is beside the
          # executable. Keep the icon in the desktop icon theme instead.
          meta = {
            description = "Desktop client for Herdr coding agents and terminals";
            homepage = "https://herdr.dev";
            license = pkgs.lib.licenses.asl20;
            mainProgram = "herdr-app";
            platforms = systems;
          };
        };
    in
    {
      overlays.default = final: _prev: {
        herdr-app = mkHerdrApp final;
      };
      packages = forAllSystems (system: {
        herdr-app = mkHerdrApp nixpkgs.legacyPackages.${system};
        default = self.packages.${system}.herdr-app;
      });
    };
}
