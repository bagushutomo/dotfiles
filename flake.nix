{
  description = "bagushutomo's dotfiles - WSL Ubuntu + Determinate Nix + Home Manager";

  # Adapted from github.com/kunchenguid/dotfiles (nix-darwin on macOS).
  # On WSL there is no nix-darwin, so this is a *standalone* Home Manager flake:
  #   - user-level config (shell, git, symlinks)  -> home.nix   (Nix / Home Manager)
  #   - packages                                  -> Brewfile   (Homebrew, hybrid setup)
  #   - system-level config (wsl.conf, apt, zsh)  -> bootstrap.sh + scripts/ (Ubuntu has no declarative system layer)
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    home-manager.url = "github:nix-community/home-manager/release-26.05";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { self, nixpkgs, home-manager, ... }:
    let
      # ---- The lines to change for a different machine ---------------------
      # bootstrap.sh checks `user` against `whoami` and `host` against `hostname`.
      user = "bagushutomo";
      host = "ocean";
      # Windows profile folder, seen from WSL. WezTerm runs on Windows and reads
      # its config from here, so home.nix copies wezterm.lua into it.
      winHome = "/mnt/c/Users/bagushutomo";
      # -----------------------------------------------------------------------

      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
    in
    {
      # `home-manager switch --flake ~/.dotfiles` picks "<user>@<host>" automatically.
      homeConfigurations."${user}@${host}" = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        extraSpecialArgs = { inherit user host winHome; };
        modules = [ ./home.nix ];
      };

      # The home-manager CLI at the exact revision in flake.lock.
      # bootstrap.sh uses it for the very first switch (before `home-manager` is on PATH).
      packages.${system}.home-manager = home-manager.packages.${system}.default;

      formatter.${system} = pkgs.nixfmt;
    };
}
