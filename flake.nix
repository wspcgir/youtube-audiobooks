{
  description = "YouTube Playlist to Audiobook Pipeline";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    m4b-tool.url = "github:sandreas/m4b-tool";
  };

  outputs = inputs@{ flake-parts, m4b-tool, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [ "x86_64-linux" "aarch64-linux" "aarch64-darwin" "x86_64-darwin" ];

      perSystem = { config, pkgs, system, ... }: {
        devShells.default = pkgs.mkShell {
          name = "audiobook-pipeline";
          
          # Native dependencies
          packages = let
            from-nixpkgs = with pkgs; [
              yt-dlp
              ffmpeg
              fd
            ];
            from-flakes = [
              m4b-tool.packages.${system}.default
            ];
          in from-nixpkgs ++ from-flakes;

          shellHook = ''
            echo "--- Audiobook Pipeline Environment Active ---"
            echo "Tools available: yt-dlp, ffmpeg, m4b-tool"
            echo "Run ./yt-to-book.sh to begin."
          '';
        };
      };
    };
}
