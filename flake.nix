{
  description = "playwright-cli bundled with Chromium and Japanese fonts";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs = { self, nixpkgs }:
    let
      forAllSystems = f: nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ]
        (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (pkgs: rec {
        playwright-cli = pkgs.callPackage ./package.nix { };
        default = playwright-cli;
      });

      checks = forAllSystems (pkgs: {
        fonts = pkgs.callPackage ./tests/fonts.nix {
          playwright-cli = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
        };
      });
    };
}
