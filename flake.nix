{
  description = "ConstructCraft, an open source BIM authoring app, built from source";

  # Inputs are pinned with tack in ./.tack (pins.toml, locked by
  # `tack update`), not here, so there is no flake.lock.
  outputs =
    { self, ... }@args:
    let
      pins = (import ./.tack) { overrides = args.tackOverrides or { }; };
      # Drop tack's own attrs so flake-parts only sees real inputs.
      inputs =
        removeAttrs pins [
          "_meta"
          "_patched"
          "__functor"
        ]
        // {
          inherit self;
        };
    in
    inputs.devfmt.lib.mkFlake { inherit inputs; } {
      # The package is only written for Linux.
      systems = inputs.nixpkgs.lib.mkForce [
        "x86_64-linux"
        "aarch64-linux"
      ];

      perSystem =
        {
          config,
          pkgs,
          system,
          ...
        }:
        {
          packages = {
            default = config.packages.constructcraft;
            constructcraft = pkgs.callPackage ./packages/constructcraft.nix {
              src = inputs.constructcraft;
              # Set here: nixpkgs has a package named palette, which
              # callPackage would pass in otherwise.
              palette = null;
            };
          };

          # Builds the app itself, so a broken release fails CI here.
          checks.constructcraft = config.packages.constructcraft;

          # devfmt's default shell plus tack, for `just update`.
          devShells.default = pkgs.mkShellNoCC {
            packages = [
              config.treefmt.build.wrapper
              pkgs.just
              inputs.tack.packages.${system}.tack
            ];
          };
        };
    };
}
