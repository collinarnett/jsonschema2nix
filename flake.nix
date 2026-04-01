{
  description = "jsonschema2nix — convert JSON Schema to Nix module options";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "x86_64-darwin"
        "aarch64-darwin"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (pkgs: {
        default = pkgs.haskellPackages.callCabal2nix "jsonschema2nix" ./. { };
      });

      devShells = forAllSystems (pkgs: {
        default = pkgs.haskellPackages.shellFor {
          packages = _: [ self.packages.${pkgs.system}.default ];
          nativeBuildInputs = with pkgs.haskellPackages; [
            cabal-install
            ghcid
          ];
        };
      });
    };
}
