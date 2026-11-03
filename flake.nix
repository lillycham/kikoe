{
  description = "kikoe: a fullscreen now-playing screen for macOS";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs =
    { nixpkgs, ... }:
    let
      system = "aarch64-darwin";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      # Swift, Metal and xcodebuild come from the system Xcode on purpose.
      # mkShellNoCC keeps Nix's clang and SDK variables out of the way of xcodebuild,
      # and lets cmake find Apple's clang for the mediaremote-adapter framework.
      devShells.${system}.default = pkgs.mkShellNoCC {
        packages = [
          pkgs.xcodegen
          pkgs.cmake
        ];
      };
    };
}
