{
  description = "Icelauncher: a Wayland app launcher built with iced and layer-shell";

  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      # Libraries Icelauncher loads while running (Wayland, X11, keyboard, graphics)
      runtimeLibsFor = pkgs: with pkgs; [
        wayland
        libxkbcommon
        vulkan-loader
        libGL
        libx11
        libxcursor
        libxi
        libxrandr
        libxcb
      ];

      mkIcelauncher = pkgs:
        let
          cargoToml = pkgs.lib.importTOML ./Cargo.toml;
          runtimeLibs = runtimeLibsFor pkgs;
        in
        pkgs.rustPlatform.buildRustPackage {
          pname = cargoToml.package.name;
          version = cargoToml.package.version;

          src = self;
          cargoLock.lockFile = ./Cargo.lock;

          nativeBuildInputs = with pkgs; [
            pkg-config
            makeWrapper
            patchelf
          ];
          buildInputs = runtimeLibs;

          # The tests write to the home folder, which does not exist in the build sandbox
          doCheck = false;

          postInstall = ''
            # Themes and the theme switcher script
            mkdir -p $out/share/icelauncher
            cp -r themes $out/share/icelauncher/themes
            install -Dm755 icelauncher-theme-switcher.sh $out/share/icelauncher/icelauncher-theme-switcher.sh
            makeWrapper ${pkgs.bash}/bin/bash $out/bin/icelauncher-theme-switcher \
              --add-flags $out/share/icelauncher/icelauncher-theme-switcher.sh
          '';

          # Libraries are added to the program itself (RUNPATH), not to the environment,
          # so the apps you start from the launcher don't inherit them.
          postFixup = ''
            patchelf --add-rpath ${pkgs.lib.makeLibraryPath runtimeLibs} $out/bin/icelauncher
          '';

          meta = {
            description = "Wayland app launcher built with iced and layer-shell";
            homepage = "https://github.com/HaruNashii/icelauncher";
            license = pkgs.lib.licenses.mit;
            mainProgram = "icelauncher";
            platforms = pkgs.lib.platforms.linux;
          };
        };
    in
    {
      packages = forAllSystems (pkgs: rec {
        icelauncher = mkIcelauncher pkgs;
        default = icelauncher;
      });

      # `nix run` starts it
      apps = forAllSystems (pkgs: rec {
        icelauncher = {
          type = "app";
          program = "${self.packages.${pkgs.stdenv.hostPlatform.system}.icelauncher}/bin/icelauncher";
        };
        default = icelauncher;
      });

      # `nix develop` gives you cargo, rust-analyzer, etc. with the libraries ready
      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          inputsFrom = [ self.packages.${pkgs.stdenv.hostPlatform.system}.icelauncher ];
          packages = with pkgs; [
            rustfmt
            clippy
            rust-analyzer
          ];

          RUST_SRC_PATH = "${pkgs.rustPlatform.rustLibSrc}";
          LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath (runtimeLibsFor pkgs);
        };
      });

      # For NixOS configs: nixpkgs.overlays = [ icelauncher.overlays.default ]; then use pkgs.icelauncher
      overlays.default = final: _prev: {
        icelauncher = mkIcelauncher final;
      };
    };
}
